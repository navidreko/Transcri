import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class SettingsWindowController: Sendable {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    func show(appState: AppState, initialTab: SettingsTab = .modes) {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 880, height: 600),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Transcri Settings"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.minSize = NSSize(width: 760, height: 520)
        window.center()
        window.isReleasedWhenClosed = false

        let rootView = SettingsRootView(initialTab: initialTab)
            .environment(appState)
        let hostingView = NSHostingView(rootView: rootView)
        window.contentView = hostingView

        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

private let orbAccent = OrbTheme.accent

enum SettingsTab: String, CaseIterable, Identifiable {
    case modes = "Modes"
    case models = "Models & AI"
    case audio = "Audio & Keys"
    case replacements = "Replacements"
    case history = "History"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .modes: return "sparkles"
        case .models: return "cpu"
        case .audio: return "mic.fill"
        case .replacements: return "arrow.left.arrow.right"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

// MARK: - Glass Card Helper

private struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 16
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    OrbTheme.pearl.opacity(0.30),
                                    OrbTheme.rose.opacity(0.16),
                                    Color.white.opacity(0.04)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.9
                        )
                }
            )
    }
}

// MARK: - Root Settings View

struct SettingsRootView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedTab: SettingsTab

    init(initialTab: SettingsTab = .modes) {
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Liquid Glass Sidebar
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    LiquidOrbView(state: .idle)
                        .frame(width: 34, height: 34)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.75))
                        .shadow(color: Color.purple.opacity(0.35), radius: 8)

                    Text("Transcri")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .padding(.top, 26)
                .padding(.horizontal, 12)

                VStack(spacing: 4) {
                    ForEach(SettingsTab.allCases) { tab in
                        SidebarTabButton(
                            tab: tab,
                            isSelected: selectedTab == tab
                        ) {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedTab = tab
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)

                Spacer()

                Button {
                    WelcomeWindowController.shared.show(appState: appState)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "hand.wave.fill")
                            .font(.system(size: 11))
                        Text("Welcome Screen")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.primary.opacity(0.05))
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 10)
                .padding(.bottom, 14)
            }
            .frame(width: 204)
            .background(
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(.ultraThinMaterial)
                    OrbTheme.ambientGlow
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea()
            )

            Divider().opacity(0.35)

            // Main Content Area
            Group {
                switch selectedTab {
                case .modes:
                    ModesSettingsTab()
                case .models:
                    ModelsSettingsTab()
                case .audio:
                    AudioKeysSettingsTab()
                case .replacements:
                    ReplacementsSettingsTab()
                case .history:
                    HistorySettingsTab()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.regularMaterial)
        }
        .frame(minWidth: 760, minHeight: 520)
        .tint(orbAccent)
        .task {
            await appState.localLLM.refresh(baseURL: appState.modesSettings.llmBaseURL)
        }
    }
}

private struct SidebarTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isSelected ? orbAccent : .secondary)
                    .frame(width: 20)

                Text(tab.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular, design: .rounded))
                    .foregroundColor(isSelected ? .primary : .secondary)

                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(OrbTheme.glassFill)
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(OrbTheme.glassBorder, lineWidth: 0.85)
                    } else if isHovering {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

// MARK: - 1. Modes Tab (Editable Built-in & Custom Modes + Live Test)

private struct ModesSettingsTab: View {
    @Environment(AppState.self) private var appState
    @State private var selectedProfileId: UUID?
    @State private var draggingProfileId: UUID?
    @State private var testInput = "ähm hallo tim kannst du mir bitte morgen die zahlen schicken danke"
    @State private var testOutput = ""
    @State private var isTesting = false
    @State private var testError: String?

    private var selectedIndex: Int? {
        let targetId = selectedProfileId ?? appState.modesSettings.activeProfileId
        return appState.modesSettings.profiles.firstIndex(where: { $0.id == targetId })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("AI Modes")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Customize Clean Up, Email, Bullet Points, or create your own writing styles.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Toggle("Enable Modes", isOn: Binding(
                    get: { appState.modesSettings.enabled },
                    set: {
                        appState.modesSettings.enabled = $0
                        appState.modesSettings.save()
                    }
                ))
                .toggleStyle(.switch)
            }
            .padding(.top, 22)
            .padding(.horizontal, 24)

            HStack(alignment: .top, spacing: 16) {
                // Mode List
                GlassCard(cornerRadius: 16, padding: 12) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("PROFILES")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.secondary)
                                .tracking(0.5)
                            Spacer()
                            Button {
                                let newProfile = ModeProfile(
                                    name: "Custom Mode",
                                    systemPrompt: "Rewrite the spoken text clearly in the same language. Respond only with the rewritten text."
                                )
                                appState.modesSettings.profiles.append(newProfile)
                                selectedProfileId = newProfile.id
                                appState.modesSettings.activeProfileId = newProfile.id
                                appState.modesSettings.enabled = true
                                appState.modesSettings.save()
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(orbAccent)
                            }
                            .buttonStyle(.plain)
                            .help("Add Custom Mode")
                        }

                        ScrollView {
                            VStack(spacing: 4) {
                                ForEach(appState.modesSettings.profiles) { profile in
                                    let isViewing = (selectedProfileId ?? appState.modesSettings.activeProfileId) == profile.id
                                    let isActive = appState.modesSettings.activeProfileId == profile.id && (appState.modesSettings.enabled || profile.isRaw)
                                    Button {
                                        selectedProfileId = profile.id
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: "line.3.horizontal")
                                                .font(.system(size: 9))
                                                .foregroundColor(.secondary.opacity(0.55))
                                            Image(systemName: profile.isRaw ? "waveform" : "sparkles")
                                                .font(.system(size: 11))
                                                .foregroundColor(isActive ? orbAccent : .secondary)
                                            Text(profile.name)
                                                .font(.system(size: 12.5, weight: isViewing ? .semibold : .regular))
                                                .lineLimit(1)
                                            Spacer()
                                            if isActive {
                                                Text("Active")
                                                    .font(.system(size: 9, weight: .semibold))
                                                    .foregroundColor(orbAccent)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(Capsule().fill(orbAccent.opacity(0.18)))
                                            }
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 9)
                                                .fill(isViewing ? Color.primary.opacity(0.08) : Color.clear)
                                        )
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .opacity(draggingProfileId == profile.id ? 0.45 : 1.0)
                                    .onDrag {
                                        draggingProfileId = profile.id
                                        return NSItemProvider(object: profile.id.uuidString as NSString)
                                    }
                                    .onDrop(
                                        of: [.text],
                                        delegate: ModeProfileDropDelegate(
                                            targetId: profile.id,
                                            draggingId: $draggingProfileId,
                                            profiles: Binding(
                                                get: { appState.modesSettings.profiles },
                                                set: {
                                                    appState.modesSettings.profiles = $0
                                                    appState.modesSettings.save()
                                                }
                                            )
                                        )
                                    )
                                }
                            }
                        }
                    }
                }
                .frame(width: 210)

                // Mode Editor + Live Test
                if let idx = selectedIndex {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            GlassCard(cornerRadius: 16, padding: 16) {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        TextField("Mode Name", text: Binding(
                                            get: { appState.modesSettings.profiles[idx].name },
                                            set: {
                                                appState.modesSettings.profiles[idx].name = $0
                                                appState.modesSettings.save()
                                            }
                                        ))
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(size: 14, weight: .semibold))

                                        Button("Set Active") {
                                            let profile = appState.modesSettings.profiles[idx]
                                            appState.modesSettings.activeProfileId = profile.id
                                            appState.modesSettings.enabled = !profile.isRaw
                                            appState.modesSettings.save()
                                        }
                                        .buttonStyle(OrbGlassButtonStyle())

                                        if !appState.modesSettings.profiles[idx].builtIn {
                                            Button(role: .destructive) {
                                                let removedId = appState.modesSettings.profiles[idx].id
                                                appState.modesSettings.profiles.remove(at: idx)
                                                if let first = appState.modesSettings.profiles.first {
                                                    selectedProfileId = first.id
                                                    if appState.modesSettings.activeProfileId == removedId {
                                                        appState.modesSettings.activeProfileId = first.id
                                                    }
                                                }
                                                appState.modesSettings.save()
                                            } label: {
                                                Image(systemName: "trash")
                                            }
                                            .buttonStyle(.bordered)
                                            .controlSize(.small)
                                        }
                                    }

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text("System Prompt")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            if appState.modesSettings.profiles[idx].builtIn,
                                               let def = ModesSettings.defaultProfiles().first(where: { $0.id == appState.modesSettings.profiles[idx].id }) {
                                                Button("Reset Default") {
                                                    appState.modesSettings.profiles[idx].systemPrompt = def.systemPrompt
                                                    appState.modesSettings.profiles[idx].name = def.name
                                                    appState.modesSettings.save()
                                                }
                                                .buttonStyle(.plain)
                                                .font(.system(size: 11))
                                                .foregroundColor(orbAccent)
                                            }
                                        }

                                        TextEditor(text: Binding(
                                            get: { appState.modesSettings.profiles[idx].systemPrompt },
                                            set: {
                                                appState.modesSettings.profiles[idx].systemPrompt = $0
                                                appState.modesSettings.save()
                                            }
                                        ))
                                        .font(.system(size: 12))
                                        .scrollContentBackground(.hidden)
                                        .padding(8)
                                        .frame(minHeight: 115)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(Color.primary.opacity(0.05))
                                        )
                                    }
                                }
                            }

                            // Live Test Card
                            GlassCard(cornerRadius: 16, padding: 16) {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Label("Live Preview", systemImage: "wand.and.stars")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Button {
                                            runLiveTest(profile: appState.modesSettings.profiles[idx])
                                        } label: {
                                            if isTesting {
                                                ProgressView().controlSize(.small)
                                            } else {
                                                Text("Test Mode")
                                            }
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                        .disabled(isTesting || appState.modesSettings.profiles[idx].isRaw)
                                    }

                                    TextField("Sample spoken input…", text: $testInput)
                                        .textFieldStyle(.roundedBorder)
                                        .font(.system(size: 12))

                                    if let testError {
                                        Text(testError)
                                            .font(.system(size: 11))
                                            .foregroundColor(.orange)
                                    } else if !testOutput.isEmpty {
                                        Text(testOutput)
                                            .font(.system(size: 12))
                                            .padding(10)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10)
                                                    .fill(orbAccent.opacity(0.10))
                                            )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
    }

    private func runLiveTest(profile: ModeProfile) {
        isTesting = true
        testError = nil
        testOutput = ""
        Task {
            defer { isTesting = false }
            do {
                testOutput = try await appState.modeProcessor.apply(
                    text: testInput,
                    profile: profile,
                    settings: appState.modesSettings
                )
            } catch {
                testError = error.localizedDescription
            }
        }
    }
}

private struct ModeProfileDropDelegate: DropDelegate {
    let targetId: UUID
    @Binding var draggingId: UUID?
    @Binding var profiles: [ModeProfile]

    func dropEntered(info: DropInfo) {
        guard let draggingId,
              draggingId != targetId,
              let fromIndex = profiles.firstIndex(where: { $0.id == draggingId }),
              let toIndex = profiles.firstIndex(where: { $0.id == targetId }) else {
            return
        }
        withAnimation(.easeInOut(duration: 0.16)) {
            profiles.move(
                fromOffsets: IndexSet(integer: fromIndex),
                toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex
            )
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingId = nil
        return true
    }
}

// MARK: - 2. Models & Local AI Tab

private struct ModelsSettingsTab: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Models & Local AI")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Manage speech-to-text engines and fast local Mac models for AI Modes.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 22)

                // Speech-to-Text Section
                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("SPEECH-TO-TEXT ENGINE")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .tracking(0.5)

                        HStack(spacing: 10) {
                            STTModelCard(
                                title: "Parakeet v3",
                                subtitle: "25 languages · Apple Neural Engine · Instant Live",
                                badge: appState.parakeet.isInitialized ? "Ready" : "Auto-download",
                                isSelected: appState.transcriptionMode == .english
                            ) {
                                appState.switchTranscriptionMode(to: .english)
                            }

                            STTModelCard(
                                title: "Whisper Large v3 Turbo",
                                subtitle: "Local whisper.cpp · 547 MB",
                                badge: appState.whisper.modelExists ? "Installed" : "547 MB",
                                isSelected: appState.transcriptionMode == .multilingual
                            ) {
                                appState.switchTranscriptionMode(to: .multilingual)
                            }
                        }

                        if appState.isModelDownloading {
                            HStack(spacing: 8) {
                                ProgressView(value: appState.modelDownloadProgress)
                                Text("Downloading Whisper… \(Int(appState.modelDownloadProgress * 100))%")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // Apple Intelligence On-Device Hero Card
                GlassCard(cornerRadius: 16, padding: 16) {
                    let isAppleSelected = appState.modesSettings.effectiveBackend == .appleIntelligence
                    let isAppleAvailable = AppleIntelligenceService.isAvailable
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.purple.opacity(0.35), Color.blue.opacity(0.28), Color.pink.opacity(0.25)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 44, height: 44)
                            Image(systemName: "apple.intelligence")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.purple, .blue, .pink],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text("Apple Intelligence")
                                    .font(.system(size: 14.5, weight: .bold, design: .rounded))
                                Text("On-Device")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundColor(.purple)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color.purple.opacity(0.16)))
                            }
                            Text("Built-in macOS Foundation Model · Zero downloads · Free & private")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)

                            HStack(spacing: 5) {
                                Circle()
                                    .fill(isAppleAvailable ? Color.green : Color.orange)
                                    .frame(width: 6, height: 6)
                                Text(AppleIntelligenceService.availabilityDescription)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.top, 1)
                        }

                        Spacer()

                        if isAppleSelected && isAppleAvailable {
                            Label("Active", systemImage: "checkmark.circle.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.green)
                        } else {
                            Button("Use Apple Intelligence") {
                                appState.modesSettings.backend = .appleIntelligence
                                appState.modesSettings.enabled = true
                                appState.modesSettings.save()
                            }
                            .buttonStyle(OrbGlassButtonStyle())
                            .disabled(!isAppleAvailable)
                        }
                    }
                }

                // Local Small LLMs (Ollama) Section
                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("FAST LOCAL MODELS FOR AI MODES (OLLAMA)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .tracking(0.5)
                                Text("Small models run locally in <1s on Apple Silicon and download automatically on click.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()

                            HStack(spacing: 6) {
                                Circle()
                                    .fill(appState.localLLM.isServerReachable ? Color.green : Color.orange)
                                    .frame(width: 7, height: 7)
                                Text(appState.localLLM.isServerReachable ? "Ollama Running" : "Ollama Offline")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)

                                Button {
                                    Task { await appState.localLLM.refresh(baseURL: appState.modesSettings.llmBaseURL) }
                                } label: {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.system(size: 11))
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }

                        if !appState.localLLM.isServerReachable {
                            HStack(spacing: 10) {
                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundColor(orbAccent)
                                Text("Install or start Ollama to download & run local Mac models automatically, or enter an OpenAI/Groq API key below.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Button("Get Ollama") {
                                    if let url = URL(string: "https://ollama.com/download") {
                                        NSWorkspace.shared.open(url)
                                    }
                                }
                                .buttonStyle(OrbGlassButtonStyle())
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(orbAccent.opacity(0.10)))
                        }

                        if let activeDownload = appState.localLLM.downloadingModel {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Downloading \(activeDownload)… \(appState.localLLM.downloadStatus)")
                                        .font(.system(size: 11, weight: .medium))
                                    Spacer()
                                    Text("\(Int(appState.localLLM.downloadProgress * 100))%")
                                        .font(.system(size: 11, design: .monospaced))
                                    Button("Cancel") { appState.localLLM.cancelPull() }
                                        .buttonStyle(.plain)
                                        .font(.system(size: 11))
                                        .foregroundColor(.red)
                                }
                                ProgressView(value: appState.localLLM.downloadProgress)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.05)))
                        }

                        if let err = appState.localLLM.lastError {
                            Text(err)
                                .font(.system(size: 11))
                                .foregroundColor(.orange)
                        }

                        VStack(spacing: 8) {
                            ForEach(CuratedLocalModel.recommended) { model in
                                let installed = appState.localLLM.isInstalled(model.id)
                                let isSelected = appState.modesSettings.effectiveBackend == .customEndpoint
                                    && appState.modesSettings.llmModel == model.id
                                let isPulling = appState.localLLM.downloadingModel == model.id

                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack(spacing: 6) {
                                            Text(model.displayName)
                                                .font(.system(size: 13, weight: .semibold))
                                            Text(model.sizeLabel)
                                                .font(.system(size: 10, design: .monospaced))
                                                .foregroundColor(.secondary)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Capsule().fill(Color.primary.opacity(0.07)))
                                            Text(model.speedLabel)
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundColor(orbAccent)
                                        }
                                        Text(model.summary)
                                            .font(.system(size: 11))
                                            .foregroundColor(.secondary)
                                    }

                                    Spacer()

                                    if isSelected && installed {
                                        Label("Active", systemImage: "checkmark.circle.fill")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(.green)
                                    } else if installed {
                                        Button("Use") {
                                            selectModel(model.id)
                                        }
                                        .buttonStyle(OrbGlassButtonStyle())
                                    } else {
                                        Button(isPulling ? "Downloading…" : "Download & Use") {
                                            appState.modesSettings.llmBaseURL = "http://localhost:11434"
                                            appState.modesSettings.llmApiKey = nil
                                            appState.modesSettings.save()
                                            appState.localLLM.pullModel(model.id, baseURL: appState.modesSettings.llmBaseURL) {
                                                selectModel(model.id)
                                            }
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.small)
                                        .disabled(!appState.localLLM.isServerReachable || appState.localLLM.downloadingModel != nil)
                                    }
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 11)
                                        .fill(isSelected ? orbAccent.opacity(0.12) : Color.primary.opacity(0.04))
                                )
                            }
                        }
                    }
                }

                // Custom Cloud / Local LLM Endpoint
                GlassCard(cornerRadius: 16, padding: 16) {
                    let isCustomActive = appState.modesSettings.effectiveBackend == .customEndpoint
                    let canActivateCustom = !appState.modesSettings.llmBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        && !appState.modesSettings.llmModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("CUSTOM LLM ENDPOINT (OLLAMA / OPENAI / GROQ / LM STUDIO)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.secondary)
                                .tracking(0.5)

                            Spacer()

                            if isCustomActive {
                                Label("Active", systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(.green)
                            } else {
                                Button("Use Custom Endpoint") {
                                    appState.modesSettings.backend = .customEndpoint
                                    appState.modesSettings.enabled = true
                                    appState.modesSettings.save()
                                }
                                .buttonStyle(OrbGlassButtonStyle())
                                .disabled(!canActivateCustom)
                            }
                        }

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Base URL").font(.system(size: 11)).foregroundColor(.secondary)
                                TextField("http://localhost:11434", text: Binding(
                                    get: { appState.modesSettings.llmBaseURL },
                                    set: {
                                        appState.modesSettings.llmBaseURL = $0
                                        appState.modesSettings.save()
                                    }
                                ))
                                .textFieldStyle(.roundedBorder)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Model Name").font(.system(size: 11)).foregroundColor(.secondary)
                                TextField("qwen2.5:1.5b / gpt-4o-mini", text: Binding(
                                    get: { appState.modesSettings.llmModel },
                                    set: {
                                        appState.modesSettings.llmModel = $0
                                        appState.modesSettings.save()
                                    }
                                ))
                                .textFieldStyle(.roundedBorder)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("API Key (optional)").font(.system(size: 11)).foregroundColor(.secondary)
                                SecureField("sk-...", text: Binding(
                                    get: { appState.modesSettings.llmApiKey ?? "" },
                                    set: {
                                        appState.modesSettings.llmApiKey = $0.isEmpty ? nil : $0
                                        appState.modesSettings.save()
                                    }
                                ))
                                .textFieldStyle(.roundedBorder)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
    }

    private func selectModel(_ modelId: String) {
        appState.modesSettings.backend = .customEndpoint
        appState.modesSettings.llmBaseURL = "http://localhost:11434"
        appState.modesSettings.llmModel = modelId
        appState.modesSettings.llmApiKey = nil
        appState.modesSettings.enabled = true
        appState.modesSettings.save()
    }
}

private struct STTModelCard: View {
    let title: String
    let subtitle: String
    let badge: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                    Spacer()
                    Text(badge)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(isSelected ? orbAccent : .secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(isSelected ? orbAccent.opacity(0.18) : Color.primary.opacity(0.06)))
                }
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? orbAccent.opacity(0.14) : Color.primary.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(isSelected ? orbAccent.opacity(0.55) : Color.clear, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 3. Audio & Keys Tab

private struct AudioKeysSettingsTab: View {
    @Environment(AppState.self) private var appState
    @StateObject private var launchManager = LaunchAtLoginManager.shared
    @State private var currentShortcut = CustomShortcutStorage.get(.toggleRecording)
    @State private var isEditingShortcut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Audio & Hotkeys")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Configure microphone, global dictation trigger, and macOS permissions.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 22)

                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("MICROPHONE")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .tracking(0.5)

                        VStack(spacing: 4) {
                            Button {
                                appState.deviceManager.selectSystemDefault()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text("System Default")
                                            .font(.system(size: 13, weight: .medium))
                                        Text(appState.deviceManager.systemDefaultDeviceName)
                                            .font(.system(size: 10.5))
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                    if appState.deviceManager.inputMode == .systemDefault {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(orbAccent)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 9)
                                        .fill(appState.deviceManager.inputMode == .systemDefault ? orbAccent.opacity(0.14) : Color.primary.opacity(0.04))
                                )
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            ForEach(appState.deviceManager.availableDevices) { device in
                                let isSelected = appState.deviceManager.inputMode == .specificDevice
                                    && appState.deviceManager.selectedDeviceUID == device.uid
                                Button {
                                    appState.deviceManager.selectDevice(device)
                                } label: {
                                    HStack {
                                        Text(device.name)
                                            .font(.system(size: 13, weight: .medium))
                                        Spacer()
                                        if isSelected {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundColor(orbAccent)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9)
                                            .fill(isSelected ? orbAccent.opacity(0.14) : Color.primary.opacity(0.04))
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("DICTATION HOTKEY")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .tracking(0.5)

                        HStack(spacing: 10) {
                            if isEditingShortcut {
                                ShortcutRecorderView(shortcut: Binding(
                                    get: { currentShortcut },
                                    set: { newShortcut in
                                        CustomShortcutStorage.set(newShortcut, for: .toggleRecording)
                                        currentShortcut = newShortcut
                                        appState.reloadShortcuts()
                                        isEditingShortcut = false
                                    }
                                ))
                                Button("Cancel") { isEditingShortcut = false }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                            } else {
                                Text(currentShortcut?.compactDisplayString ?? "Not Set")
                                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.07)))

                                Button("Record Custom") { isEditingShortcut = true }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)

                                Button("Use Mac Mic (F5)") {
                                    CustomShortcutStorage.set(.macMic, for: .toggleRecording)
                                    currentShortcut = .macMic
                                    appState.reloadShortcuts()
                                }
                                .buttonStyle(OrbGlassButtonStyle())
                            }
                            Spacer()
                        }
                    }
                }

                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("PERMISSIONS")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .tracking(0.5)

                        PermissionStatusRow(
                            title: "Microphone",
                            granted: appState.permissions.microphoneGranted
                        ) { appState.permissions.openMicrophoneSettings() }

                        PermissionStatusRow(
                            title: "Accessibility",
                            granted: appState.permissions.accessibilityGranted
                        ) { appState.permissions.openAccessibilitySettings() }

                        PermissionStatusRow(
                            title: "Input Monitoring",
                            granted: appState.permissions.inputMonitoringGranted
                        ) {
                            appState.permissions.requestInputMonitoring()
                            appState.permissions.openInputMonitoringSettings()
                        }
                    }
                }

                GlassCard(cornerRadius: 16, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Launch Transcri automatically at login", isOn: Binding(
                            get: { launchManager.isEnabled },
                            set: { launchManager.isEnabled = $0 }
                        ))
                        .toggleStyle(.switch)

                        Divider().opacity(0.3)

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Recordings & Files")
                                    .font(.system(size: 13, weight: .medium))
                                Text("Open local audio files and model storage in Finder.")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button {
                                NSWorkspace.shared.selectFile(
                                    nil,
                                    inFileViewerRootedAtPath: Recording.baseDirectory.deletingLastPathComponent().path
                                )
                            } label: {
                                Label("Open Folder", systemImage: "folder.fill")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .onAppear {
            launchManager.refresh()
            appState.permissions.refresh()
        }
    }
}

private struct PermissionStatusRow: View {
    let title: String
    let granted: Bool
    let openAction: () -> Void

    var body: some View {
        HStack {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundColor(granted ? .green : .orange)
            Text(title)
                .font(.system(size: 13, weight: .medium))
            Spacer()
            if granted {
                Text("Granted")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            } else {
                Button("Open Settings", action: openAction)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
    }
}

// MARK: - 4. Replacements Tab

private struct ReplacementsSettingsTab: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Text Replacements")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Automatically fix names, acronyms, and custom phrases after transcription.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .padding(.top, 22)
            .padding(.horizontal, 24)

            GlassCard(cornerRadius: 16, padding: 8) {
                ReplacementsView(
                    settings: Binding(
                        get: { appState.replacementSettings },
                        set: { appState.replacementSettings = $0 }
                    ),
                    onSave: { appState.replacementSettings.save() }
                )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)

            Spacer()
        }
    }
}

// MARK: - 5. History & Stats Tab

private struct HistorySettingsTab: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""

    private var filtered: [Recording] {
        let items = appState.recordingStore.recordings
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter { ($0.transcription?.text.lowercased().contains(q) ?? false) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("History & Stats")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Text("Search, copy, or re-transcribe recent recordings.")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                TextField("Search transcriptions…", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
            }
            .padding(.top, 22)
            .padding(.horizontal, 24)

            StatsBarView()
                .padding(.horizontal, 24)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(filtered) { recording in
                        GlassCard(cornerRadius: 12, padding: 12) {
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(recording.transcription?.text ?? (recording.status == .cancelled ? "Canceled recording" : "No transcription"))
                                        .font(.system(size: 12.5))
                                        .foregroundColor(recording.transcription != nil ? .primary : .secondary)
                                        .textSelection(.enabled)
                                    Text("\(recording.configuration.voiceModel) · \(recording.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if let text = recording.transcription?.text {
                                    Button {
                                        appState.pasteboard.copy(text)
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    .help("Copy")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }
}
