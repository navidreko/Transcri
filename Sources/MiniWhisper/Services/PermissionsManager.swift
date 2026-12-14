import Foundation
import AVFoundation
import AppKit
import Observation

@Observable
@MainActor
final class PermissionsManager: Sendable {
    private(set) var microphoneGranted = false
    private(set) var accessibilityGranted = false
    private(set) var inputMonitoringGranted = false

    var onAllGranted: (() -> Void)?

    private var pollTimer: Timer?
    private var wasAllGranted = false

    init() {
        refresh()
        wasAllGranted = allGranted
    }

    func refresh() {
        microphoneGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        accessibilityGranted = AXIsProcessTrusted()
        inputMonitoringGranted = CGPreflightListenEventAccess()

        if allGranted && !wasAllGranted {
            wasAllGranted = true
            onAllGranted?()
        }
    }

    var allGranted: Bool {
        microphoneGranted && accessibilityGranted && inputMonitoringGranted
    }

    // MARK: - Requests

    func requestMicrophone() async {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            microphoneGranted = granted
        } else {
            openMicrophoneSettings()
        }
    }

    func requestAccessibility() {
        let options: NSDictionary = ["AXTrustedCheckOptionPrompt": false]
        AXIsProcessTrustedWithOptions(options)
    }

    func requestInputMonitoring() {
        CGRequestListenEventAccess()
    }

    // MARK: - System Settings

    func openMicrophoneSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Polling

    func startPolling() {
        guard pollTimer == nil else { return }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.refresh()
                if self.allGranted {
                    self.stopPolling()
                }
            }
        }
    }

    func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }
}
