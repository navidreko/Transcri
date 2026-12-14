import AppKit
import SwiftUI

enum OnboardingStorage {
    private static let key = "TranscriHasCompletedOnboarding"

    static var hasCompleted: Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    static func markCompleted() {
        UserDefaults.standard.set(true, forKey: key)
    }
}

@MainActor
final class WelcomeWindowController: Sendable {
    static let shared = WelcomeWindowController()

    private var window: NSWindow?

    func show(appState: AppState) {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 600),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Welcome to Transcri"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.center()
        window.isReleasedWhenClosed = false

        let rootView = WelcomeView(onFinish: { [weak self] openSettings in
            OnboardingStorage.markCompleted()
            self?.window?.close()
            if openSettings {
                SettingsWindowController.shared.show(appState: appState, initialTab: .modes)
            }
        })
        .environment(appState)

        window.contentView = NSHostingView(rootView: rootView)
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct WelcomeView: View {
    @Environment(AppState.self) private var appState
    var onFinish: (Bool) -> Void

    @State private var micSelected = CustomShortcutStorage.get(.toggleRecording)?.isMicKey == true

    var body: some View {
        ZStack {
            VisualEffectBackdrop()
                .ignoresSafeArea()

            VStack(spacing: 22) {
                // Hero Metal Liquid Orb
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.purple.opacity(0.28), Color.blue.opacity(0.08), Color.clear],
                                center: .center,
                                startRadius: 12,
                                endRadius: 90
                            )
                        )
                        .frame(width: 180, height: 180)

                    LiquidOrbView(state: .thinking)
                        .frame(width: 124, height: 124)
                        .clipShape(Circle())
                        .shadow(color: Color.purple.opacity(0.38), radius: 22, y: 8)
                }
                .padding(.top, 28)

                VStack(spacing: 6) {
                    Text("Welcome to Transcri")
                        .font(.system(size: 28, weight: .bold, design: .rounded))

                    Text("On-device voice-to-text with live Parakeet v3 & AI Modes.")
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Setup Checklist Card
                VStack(spacing: 10) {
                    WelcomeSetupRow(
                        icon: "mic.fill",
                        title: "Microphone Access",
                        subtitle: appState.permissions.microphoneGranted ? "Ready to record" : "Needed to hear your voice",
                        isDone: appState.permissions.microphoneGranted
                    ) {
                        Task { await appState.permissions.requestMicrophone() }
                    }

                    WelcomeSetupRow(
                        icon: "keyboard",
                        title: "Accessibility & Input Monitoring",
                        subtitle: (appState.permissions.accessibilityGranted && appState.permissions.inputMonitoringGranted)
                            ? "Global hotkeys active"
                            : "Required for Mac Mic (F5) key",
                        isDone: appState.permissions.accessibilityGranted && appState.permissions.inputMonitoringGranted
                    ) {
                        if !appState.permissions.accessibilityGranted {
                            appState.permissions.openAccessibilitySettings()
                        }
                        if !appState.permissions.inputMonitoringGranted {
                            appState.permissions.requestInputMonitoring()
                            appState.permissions.openInputMonitoringSettings()
                        }
                    }

                    WelcomeSetupRow(
                        icon: "sparkles",
                        title: "Replace macOS Dictation (F5)",
                        subtitle: micSelected ? "Mac Mic (F5) is set as your trigger" : "One click to bind the Mac Mic key",
                        isDone: micSelected
                    ) {
                        CustomShortcutStorage.set(.macMic, for: .toggleRecording)
                        appState.reloadShortcuts()
                        micSelected = true
                    }
                }
                .padding(16)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.32), Color.white.opacity(0.06)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                )
                .padding(.horizontal, 28)

                Spacer()

                HStack(spacing: 12) {
                    Button {
                        onFinish(true)
                    } label: {
                        Text("Open Settings & Modes")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(.ultraThinMaterial)
                                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.25), lineWidth: 0.9))
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        onFinish(false)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Start Dictating")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.primary)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background(
                            ZStack {
                                Capsule()
                                    .fill(.regularMaterial)
                                Capsule().fill(OrbTheme.glassFill)
                                Capsule().fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.22), Color.clear],
                                        startPoint: .top,
                                        endPoint: .center
                                    )
                                )
                                Capsule().strokeBorder(OrbTheme.glassBorder, lineWidth: 1.1)
                            }
                        )
                        .shadow(color: OrbTheme.rose.opacity(0.28), radius: 14, y: 4)
                        .shadow(color: OrbTheme.magenta.opacity(0.18), radius: 6, y: 1)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 26)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(OrbTheme.accent)
        .onAppear {
            appState.permissions.refresh()
        }
    }
}

private struct WelcomeSetupRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let isDone: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(isDone ? Color.green.opacity(0.16) : Color.accentColor.opacity(0.14))
                    .frame(width: 34, height: 34)
                Image(systemName: isDone ? "checkmark" : icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isDone ? .green : .accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if !isDone {
                Button("Set Up", action: action)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
    }
}

private struct VisualEffectBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
