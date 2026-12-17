import Foundation
import Observation
import AppKit
import AVFoundation
import UserNotifications
import os.log
@preconcurrency import FluidAudio

private let appStateLog = Logger(subsystem: Logger.subsystem, category: "AppState")

@Observable
@MainActor
final class AppState: Sendable {
    let recorder = AudioRecorder()
    let deviceManager = AudioDeviceManager()
    let parakeet = ParakeetProvider()
    let whisper = WhisperProvider()
    let customProvider = CustomProvider()
    let recordingStore = RecordingStore()
    let analyticsStore = AnalyticsStore()
    let permissions = PermissionsManager()
    let pasteboard = PasteboardService()
    let modeProcessor = ModeProcessor()
    let localLLM = LocalLLMManager()
    let toast = ToastWindowController.shared

    var replacementSettings = ReplacementSettings.load()
    var modesSettings = ModesSettings.load()
    var transcriptionMode: TranscriptionMode = TranscriptionModeStorage.load()
    var customProviderSettings = CustomProviderSettings.load()
    var liveTranscript: String = ""

    let maxRecordingDuration: TimeInterval = 600.0  // 10 minutes
    var warningDuration: TimeInterval { maxRecordingDuration * 0.8 }  // 8 minutes

    private var warningShown = false
    private var durationCheckTimer: Timer?
    private var currentRecordingId: String?
    private var captureTransitionInFlight = false
    private var streamingFeedTask: Task<Void, Never>?

    var onRecordingStarted: (() -> Void)?
    var onRecordingEnded: (() -> Void)?

    var isModelLoaded: Bool {
        switch transcriptionMode {
        case .english: return parakeet.isInitialized
        case .multilingual: return whisper.isInitialized
        case .custom: return customProviderSettings.isConfigured
        }
    }

    var isModelDownloading: Bool { whisper.isDownloading }
    var modelDownloadProgress: Double { whisper.downloadProgress }

    init() {
        recorder.onRecordingInterrupted = { [weak self] message in
            guard let self else { return }
            stopDurationChecks()
            Task { await self.stopLiveStreaming() }
            onRecordingEnded?()
            currentRecordingId = nil
            captureTransitionInFlight = false
            toast.showError(title: "Recording Failed", message: message)
            recorder.reset()
        }
    }

    // MARK: - Initialization

    func preloadModel() {
        Task {
            do {
                switch transcriptionMode {
                case .english:
                    try await parakeet.initialize()
                case .multilingual:
                    guard whisper.modelExists else { return }
                    try await whisper.initialize()
                case .custom:
                    break
                }
            } catch {
                toast.showError(title: "Model Load Failed", message: error.localizedDescription)
            }
        }
    }

    func switchTranscriptionMode(to mode: TranscriptionMode) {
        guard mode != transcriptionMode else { return }

        if recorder.state.isRecording {
            toast.showError(title: "Cannot Switch", message: "Stop recording before switching models.")
            return
        }

        if recorder.state == .processing {
            return
        }

        switch transcriptionMode {
        case .english: parakeet.unload()
        case .multilingual: whisper.unload()
        case .custom: break
        }

        transcriptionMode = mode
        TranscriptionModeStorage.save(mode)

        Task {
            do {
                switch mode {
                case .english:
                    try await parakeet.initialize()
                case .multilingual:
                    try await whisper.initialize()
                case .custom:
                    break
                }
            } catch {
                toast.showError(title: "Model Load Failed", message: error.localizedDescription)
            }
        }
    }

    // MARK: - Recording

    func toggleRecording() {
        if recorder.state.isRecording {
            stopAndTranscribe()
        } else {
            startRecording()
        }
    }

    func startRecording() {
        Task { await startRecordingFlow() }
    }

    func stopAndTranscribe() {
        Task { await stopAndTranscribeFlow() }
    }

    func cancelRecording() {
        Task { await cancelRecordingFlow() }
    }

    func retranscribe(_ recording: Recording) {
        guard recorder.state.isIdle else {
            toast.showError(title: "Busy", message: "Wait for the current recording/transcription to finish.")
            return
        }
        guard recording.canRetranscribe else {
            toast.showError(title: "Cannot Re-transcribe", message: "Audio file is no longer available.")
            return
        }

        recorder.state = .processing

        Task {
            await retranscribeCancelledRecording(recording)
        }
    }

    /// Re-transcribe a completed recording with the currently active model,
    /// creating a new history entry. Does not auto-paste — the user copies
    /// from the new history row manually.
    func retranscribeAsNew(_ recording: Recording) {
        guard recorder.state.isIdle else {
            toast.showError(title: "Busy", message: "Wait for the current recording/transcription to finish.")
            return
        }
        guard recording.canRetranscribeAsNew else {
            toast.showError(title: "Cannot Re-transcribe", message: "Audio file is no longer available.")
            return
        }

        recorder.state = .processing

        Task {
            await retranscribeAsNewEntry(from: recording)
        }
    }

    func transcribeImportedFile(at sourceURL: URL) {
        guard recorder.state.isIdle else {
            toast.showError(title: "Busy", message: "Wait for the current recording/transcription to finish.")
            return
        }
        guard isModelLoaded else {
            toast.showError(title: "Model Not Ready", message: "Please wait for the model to finish loading.")
            return
        }

        recorder.state = .processing

        Task {
            await transcribeImportedFileFlow(sourceURL: sourceURL)
        }
    }

    private func transcribeImportedFileFlow(sourceURL: URL) async {
        let recordingId = Recording.generateId()
        let dir = Recording.baseDirectory.appendingPathComponent(recordingId)
        let targetWavURL = dir.appendingPathComponent("audio.wav")

        let accessing = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if accessing { sourceURL.stopAccessingSecurityScopedResource() }
        }

        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let audioDuration = try await Self.convertToWav16kMono(from: sourceURL, to: targetWavURL)

            let result: TranscriptionResult
            switch transcriptionMode {
            case .english:
                result = try await parakeet.transcribe(audioURL: targetWavURL)
            case .multilingual:
                result = try await whisper.transcribe(audioURL: targetWavURL)
            case .custom:
                result = try await customProvider.transcribe(audioURL: targetWavURL, settings: customProviderSettings)
            }

            guard recorder.state == .processing else { return }

            guard !result.text.isEmpty else {
                recorder.reset()
                toast.showError(title: "Empty Transcription", message: "No speech detected in \(sourceURL.lastPathComponent).")
                return
            }

            let finalText = await applyReplacementsAndMode(result.text)
            pasteboard.copy(finalText)

            let fileSize = (try? FileManager.default.attributesOfItem(atPath: targetWavURL.path)[.size] as? Int64) ?? 0
            let recording = Recording(
                id: recordingId,
                createdAt: Date(),
                recording: RecordingInfo(
                    duration: audioDuration,
                    sampleRate: 16000,
                    channels: 1,
                    fileSize: fileSize,
                    inputDevice: sourceURL.lastPathComponent
                ),
                transcription: RecordingTranscription(
                    text: finalText,
                    segments: result.segments,
                    language: result.language,
                    model: result.model,
                    transcriptionDuration: result.duration
                ),
                configuration: RecordingConfiguration(
                    voiceModel: result.model,
                    language: result.language
                ),
                status: .completed
            )

            try recordingStore.saveWithExistingAudio(recording)
            analyticsStore.record(
                duration: audioDuration,
                wordCount: result.text.split(separator: " ").count
            )
            recorder.reset()
            toast.show(ToastMessage(
                type: .success,
                title: "Transcribed & Copied",
                message: "\(sourceURL.lastPathComponent) copied to clipboard"
            ))
        } catch {
            guard recorder.state == .processing else { return }
            try? FileManager.default.removeItem(at: dir)
            recorder.reset()
            toast.showError(title: "File Transcription Failed", message: error.localizedDescription)
        }
    }

    /// Converts any dropped audio/video file to 16 kHz mono WAV using `afconvert`
    /// (built into macOS) with an `ffmpeg` fallback for video/ogg/webm containers.
    nonisolated private static func convertToWav16kMono(from sourceURL: URL, to targetURL: URL) async throws -> TimeInterval {
        try await Task.detached(priority: .userInitiated) {
            func run(_ executable: String, _ args: [String]) -> Int32 {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: executable)
                p.arguments = args
                p.standardOutput = FileHandle.nullDevice
                p.standardError = FileHandle.nullDevice
                do {
                    try p.run()
                    p.waitUntilExit()
                    return p.terminationStatus
                } catch {
                    return -1
                }
            }

            // 1. Try macOS built-in afconvert (handles wav, m4a, mp3, aac, caf, aiff, flac, mp4 audio)
            let afStatus = run("/usr/bin/afconvert", [
                "-f", "WAVE",
                "-d", "LEI16@16000",
                "-c", "1",
                sourceURL.path,
                targetURL.path
            ])

            if afStatus != 0 || !FileManager.default.fileExists(atPath: targetURL.path) {
                // 2. Fallback to ffmpeg if installed (handles mov, mkv, webm, ogg, opus, etc.)
                let ffmpegPaths = ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"]
                var converted = false
                for ffmpeg in ffmpegPaths where FileManager.default.isExecutableFile(atPath: ffmpeg) {
                    let st = run(ffmpeg, [
                        "-y", "-i", sourceURL.path,
                        "-vn", "-acodec", "pcm_s16le", "-ar", "16000", "-ac", "1",
                        targetURL.path
                    ])
                    if st == 0 && FileManager.default.fileExists(atPath: targetURL.path) {
                        converted = true
                        break
                    }
                }
                if !converted {
                    throw NSError(
                        domain: "TranscriImport",
                        code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Unsupported audio/video format: \(sourceURL.lastPathComponent)"]
                    )
                }
            }

            let audioFile = try AVAudioFile(forReading: targetURL)
            let duration = Double(audioFile.length) / max(1, audioFile.processingFormat.sampleRate)
            return duration
        }.value
    }

    // MARK: - Transcription

    private func transcribe(audioURL: URL, recordingId: String, duration: TimeInterval, sampleRate: Double, inputDeviceName: String) async {
        do {
            let result: TranscriptionResult
            switch transcriptionMode {
            case .english:
                result = try await parakeet.transcribe(audioURL: audioURL)
            case .multilingual:
                result = try await whisper.transcribe(audioURL: audioURL)
            case .custom:
                result = try await customProvider.transcribe(audioURL: audioURL, settings: customProviderSettings)
            }

            // Guard against stale callback: if the user rapid-tapped and started a new
            // recording while transcription was in-flight, the state has moved on.
            // Applying this result would desync state from the active recording.
            guard recorder.state == .processing else { return }

            guard !result.text.isEmpty else {
                recorder.reset()
                toast.showError(title: "Empty Transcription", message: "No speech detected in recording.")
                return
            }

            let finalText = await applyReplacementsAndMode(result.text)

            pasteboard.copyAndPaste(finalText)

            let fileSize = (try? FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? Int64) ?? 0

            let recording = Recording(
                id: recordingId,
                createdAt: Date(),
                recording: RecordingInfo(
                    duration: duration,
                    sampleRate: sampleRate,
                    channels: 1,
                    fileSize: fileSize,
                    inputDevice: inputDeviceName
                ),
                transcription: RecordingTranscription(
                    text: finalText,
                    segments: result.segments,
                    language: result.language,
                    model: result.model,
                    transcriptionDuration: result.duration
                ),
                configuration: RecordingConfiguration(
                    voiceModel: result.model,
                    language: result.language
                ),
                status: .completed
            )

            try recordingStore.saveWithExistingAudio(recording)
            analyticsStore.record(
                duration: duration,
                wordCount: result.text.split(separator: " ").count
            )
            recorder.reset()

        } catch {
            guard recorder.state == .processing else { return }
            recorder.reset()
            toast.showError(title: "Transcription Failed", message: error.localizedDescription)

            // Save failed recording metadata (audio file may or may not exist)
            let recording = Recording(
                id: recordingId,
                createdAt: Date(),
                recording: RecordingInfo(
                    duration: duration,
                    sampleRate: sampleRate,
                    channels: 1,
                    fileSize: 0,
                    inputDevice: inputDeviceName
                ),
                transcription: nil,
                configuration: RecordingConfiguration(
                    voiceModel: transcriptionMode.modelDisplayName,
                    language: "en"
                ),
                status: .failed
            )
            // Use saveMetadataOnly for failed recordings since audio may not exist
            try? recordingStore.saveFailedRecording(recording)
        }
    }

    private func retranscribeCancelledRecording(_ recording: Recording) async {
        do {
            let result: TranscriptionResult
            switch transcriptionMode {
            case .english:
                result = try await parakeet.transcribe(audioURL: recording.audioURL)
            case .multilingual:
                result = try await whisper.transcribe(audioURL: recording.audioURL)
            case .custom:
                result = try await customProvider.transcribe(audioURL: recording.audioURL, settings: customProviderSettings)
            }

            guard recorder.state == .processing else { return }

            guard !result.text.isEmpty else {
                recorder.reset()
                toast.showError(title: "Empty Transcription", message: "No speech detected in recording.")
                return
            }

            let finalText = await applyReplacementsAndMode(result.text)

            pasteboard.copyAndPaste(finalText)

            let fileSize = (try? FileManager.default.attributesOfItem(atPath: recording.audioURL.path)[.size] as? Int64) ?? 0
            let updatedRecording = Recording(
                id: recording.id,
                createdAt: recording.createdAt,
                recording: RecordingInfo(
                    duration: recording.recording.duration,
                    sampleRate: recording.recording.sampleRate,
                    channels: recording.recording.channels,
                    fileSize: fileSize,
                    inputDevice: recording.recording.inputDevice
                ),
                transcription: RecordingTranscription(
                    text: finalText,
                    segments: result.segments,
                    language: result.language,
                    model: result.model,
                    transcriptionDuration: result.duration
                ),
                configuration: RecordingConfiguration(
                    voiceModel: result.model,
                    language: result.language
                ),
                status: .completed
            )

            try recordingStore.saveWithExistingAudio(updatedRecording)
            analyticsStore.record(
                duration: recording.recording.duration,
                wordCount: result.text.split(separator: " ").count
            )
            recorder.reset()
        } catch {
            guard recorder.state == .processing else { return }
            recorder.reset()
            toast.showError(title: "Re-transcription Failed", message: error.localizedDescription)
        }
    }

    /// Creates a new recording entry by re-transcribing an existing completed
    /// recording's audio with the currently active model. Hard-links the audio
    /// file so both entries share the same bytes on disk.
    private func retranscribeAsNewEntry(from source: Recording) async {
        let newId = Recording.generateId()
        let newDir = Recording.baseDirectory.appendingPathComponent(newId)
        let newAudioURL = newDir.appendingPathComponent("audio.wav")

        do {
            try FileManager.default.createDirectory(at: newDir, withIntermediateDirectories: true)
            // Hard-link avoids doubling disk usage; if one entry's WAV is
            // retention-cleaned the other still works independently.
            try FileManager.default.linkItem(at: source.audioURL, to: newAudioURL)
        } catch {
            recorder.reset()
            toast.showError(title: "Re-transcription Failed", message: "Could not prepare audio: \(error.localizedDescription)")
            return
        }

        do {
            let result: TranscriptionResult
            switch transcriptionMode {
            case .english:
                result = try await parakeet.transcribe(audioURL: newAudioURL)
            case .multilingual:
                result = try await whisper.transcribe(audioURL: newAudioURL)
            case .custom:
                result = try await customProvider.transcribe(audioURL: newAudioURL, settings: customProviderSettings)
            }

            guard recorder.state == .processing else { return }

            guard !result.text.isEmpty else {
                recorder.reset()
                toast.showError(title: "Empty Transcription", message: "No speech detected in recording.")
                return
            }

            let finalText = await applyReplacementsAndMode(result.text)

            let fileSize = (try? FileManager.default.attributesOfItem(atPath: newAudioURL.path)[.size] as? Int64) ?? 0
            let newRecording = Recording(
                id: newId,
                createdAt: Date(),
                recording: RecordingInfo(
                    duration: source.recording.duration,
                    sampleRate: source.recording.sampleRate,
                    channels: source.recording.channels,
                    fileSize: fileSize,
                    inputDevice: source.recording.inputDevice
                ),
                transcription: RecordingTranscription(
                    text: finalText,
                    segments: result.segments,
                    language: result.language,
                    model: result.model,
                    transcriptionDuration: result.duration
                ),
                configuration: RecordingConfiguration(
                    voiceModel: result.model,
                    language: result.language
                ),
                status: .completed
            )

            try recordingStore.saveWithExistingAudio(newRecording)
            analyticsStore.record(
                duration: source.recording.duration,
                wordCount: result.text.split(separator: " ").count
            )
            recorder.reset()
        } catch {
            guard recorder.state == .processing else { return }
            recorder.reset()
            toast.showError(title: "Re-transcription Failed", message: error.localizedDescription)
        }
    }

    // MARK: - Duration Monitoring

    private func startDurationChecks() {
        durationCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkDuration()
            }
        }
    }

    private func stopDurationChecks() {
        durationCheckTimer?.invalidate()
        durationCheckTimer = nil
    }

    private func checkDuration() {
        let duration = recorder.currentDuration

        if duration >= warningDuration && !warningShown {
            warningShown = true
            let remaining = Int(maxRecordingDuration - duration)
            toast.show(ToastMessage(
                type: .warning,
                title: "Recording Limit",
                message: "Recording will stop in \(remaining / 60) min \(remaining % 60) sec"
            ))

            let content = UNMutableNotificationContent()
            content.title = "Recording Limit"
            content.body = "Recording will automatically stop in ~2 minutes"
            let request = UNNotificationRequest(identifier: "recording-warning", content: content, trigger: nil)
            Task {
                try? await UNUserNotificationCenter.current().add(request)
            }
        }

        if duration >= maxRecordingDuration {
            stopAndTranscribe()
        }
    }

    private func startRecordingFlow() async {
        guard !captureTransitionInFlight else { return }
        captureTransitionInFlight = true
        defer { captureTransitionInFlight = false }

        guard recorder.state.isIdle else { return }
        guard isModelLoaded else {
            if transcriptionMode == .custom {
                toast.showError(title: "Not Configured", message: "Configure your custom endpoint before recording.")
            } else {
                toast.showError(title: "Model Not Ready", message: "Please wait for the model to finish loading.")
            }
            return
        }

        let recordingId = Recording.generateId()
        currentRecordingId = recordingId
        warningShown = false

        guard let resolvedDevice = deviceManager.resolveRecordingDevice() else {
            toast.showError(title: "Recording Failed", message: "No audio input device available")
            recorder.reset()
            currentRecordingId = nil
            return
        }

        if resolvedDevice.requestedMode == .specificDevice && resolvedDevice.didFallbackToSystemDefault {
            toast.show(ToastMessage(
                type: .warning,
                title: "Mic Unavailable",
                message: "Selected mic not found, using system default"
            ))
        }

        let dir = Recording.baseDirectory.appendingPathComponent(recordingId)
        let audioURL = dir.appendingPathComponent("audio.wav")

        do {
            try await recorder.startRecording(to: audioURL, resolvedDevice: resolvedDevice)
            startDurationChecks()
            startLiveStreaming(sampleRate: recorder.actualSampleRate)
            onRecordingStarted?()
        } catch {
            toast.showError(title: "Recording Failed", message: error.localizedDescription)
            recorder.reset()
            currentRecordingId = nil
        }
    }

    private func stopAndTranscribeFlow() async {
        guard !captureTransitionInFlight else { return }
        captureTransitionInFlight = true
        defer { captureTransitionInFlight = false }

        guard recorder.state.isRecording else { return }

        stopDurationChecks()
        await stopLiveStreaming()
        onRecordingEnded?()

        let duration = recorder.currentDuration
        let sampleRate = recorder.actualSampleRate
        let inputDeviceName = recorder.actualInputDeviceName

        guard duration >= 1.0 else {
            await recorder.cancelRecording()
            recorder.reset()
            currentRecordingId = nil
            return
        }

        guard let audioURL = await recorder.stopRecording() else {
            recorder.reset()
            currentRecordingId = nil
            return
        }

        let recordingId = currentRecordingId ?? Recording.generateId()
        currentRecordingId = nil

        await transcribe(
            audioURL: audioURL,
            recordingId: recordingId,
            duration: duration,
            sampleRate: sampleRate,
            inputDeviceName: inputDeviceName
        )
    }

    private func cancelRecordingFlow() async {
        guard !captureTransitionInFlight else { return }
        captureTransitionInFlight = true
        defer { captureTransitionInFlight = false }

        guard recorder.state.isRecording else { return }

        stopDurationChecks()
        await stopLiveStreaming()
        onRecordingEnded?()

        let duration = recorder.currentDuration
        let sampleRate = recorder.actualSampleRate
        let inputDeviceName = recorder.actualInputDeviceName
        let recordingId = currentRecordingId ?? Recording.generateId()
        currentRecordingId = nil

        guard let audioURL = await recorder.stopRecording() else {
            recorder.reset()
            return
        }
        recorder.reset()

        let fileSize = (try? FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? Int64) ?? 0
        let recording = Recording(
            id: recordingId,
            createdAt: Date(),
            recording: RecordingInfo(
                duration: duration,
                sampleRate: sampleRate,
                channels: 1,
                fileSize: fileSize,
                inputDevice: inputDeviceName
            ),
            transcription: nil,
            configuration: RecordingConfiguration(
                voiceModel: transcriptionMode.modelDisplayName,
                language: "en"
            ),
            status: .cancelled
        )

        do {
            try recordingStore.saveWithExistingAudio(recording)
        } catch {
            toast.showError(title: "Cancel Save Failed", message: error.localizedDescription)
        }
    }

    // MARK: - Shortcuts

    func reloadShortcuts() {
        CustomShortcutMonitor.shared.reloadShortcuts()
    }

    // MARK: - Modes & Live Streaming

    private func applyReplacementsAndMode(_ rawText: String) async -> String {
        var text = rawText
        if replacementSettings.enabled {
            let processor = ReplacementProcessor(rules: replacementSettings.enabledRules)
            text = processor.apply(to: text)
        }

        guard modesSettings.enabled,
              let profile = modesSettings.activeProfile,
              !profile.isRaw else {
            return text
        }

        do {
            return try await modeProcessor.apply(text: text, profile: profile, settings: modesSettings)
        } catch {
            if modesSettings.fallbackToRawOnError {
                toast.show(ToastMessage(
                    type: .warning,
                    title: "Mode Fallback",
                    message: error.localizedDescription
                ))
                return text
            }
            toast.showError(title: "Mode Failed", message: error.localizedDescription)
            return text
        }
    }

    private func startLiveStreaming(sampleRate: Double) {
        liveTranscript = ""
        guard transcriptionMode == .english, parakeet.isInitialized else {
            return
        }

        streamingFeedTask = Task { [weak self] in
            var accumulated16k: [Float] = []
            accumulated16k.reserveCapacity(16000 * 22)
            let maxSamples = 16000 * 20
            var hasDetectedSpeech = false
            var samplesSinceLastPass = 0
            var speechSamplesAddedSinceLastPass = false

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                guard !Task.isCancelled, let self, self.recorder.state.isRecording else { break }

                let rawSamples = self.recorder.drainStreamingSamples()
                guard !rawSamples.isEmpty else { continue }

                let resampled = Self.resampleLinearTo16k(rawSamples, from: sampleRate)
                var sumSq: Float = 0
                for s in resampled { sumSq += s * s }
                let rms = sqrtf(sumSq / Float(max(1, resampled.count)))
                if rms > 0.012 {
                    hasDetectedSpeech = true
                    speechSamplesAddedSinceLastPass = true
                }

                accumulated16k.append(contentsOf: resampled)
                if accumulated16k.count > maxSamples {
                    accumulated16k.removeFirst(accumulated16k.count - maxSamples)
                }
                samplesSinceLastPass += resampled.count

                // Only run once real speech was detected and >= 0.35s of new audio arrived
                guard hasDetectedSpeech,
                      speechSamplesAddedSinceLastPass,
                      accumulated16k.count >= 6400,
                      samplesSinceLastPass >= 5600 else {
                    continue
                }

                samplesSinceLastPass = 0
                speechSamplesAddedSinceLastPass = false
                let snapshot = accumulated16k

                do {
                    let text = try await self.parakeet.transcribeLiveSamples(snapshot)
                    guard !Task.isCancelled, self.recorder.state.isRecording else { break }
                    if !text.isEmpty {
                        self.liveTranscript = text
                    }
                } catch {
                    appStateLog.error("Live transcription pass failed: \(error.localizedDescription)")
                }
            }
        }
    }

    nonisolated private static func resampleLinearTo16k(_ samples: [Float], from sampleRate: Double) -> [Float] {
        let targetRate = 16000.0
        guard sampleRate > 0, abs(sampleRate - targetRate) > 1.0 else { return samples }
        let ratio = sampleRate / targetRate
        let outCount = Int(Double(samples.count) / ratio)
        guard outCount > 0 else { return [] }
        var out = [Float](repeating: 0, count: outCount)
        let maxIdx = samples.count - 1
        for i in 0..<outCount {
            let pos = Double(i) * ratio
            let idx = Int(pos)
            let frac = Float(pos - Double(idx))
            let s0 = samples[min(idx, maxIdx)]
            let s1 = samples[min(idx + 1, maxIdx)]
            out[i] = s0 + (s1 - s0) * frac
        }
        return out
    }

    private func stopLiveStreaming() async {
        let task = streamingFeedTask
        streamingFeedTask = nil
        task?.cancel()
        await task?.value
        liveTranscript = ""
    }

}
