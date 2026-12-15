import AppKit
import Observation
import SwiftUI

@Observable
@MainActor
final class OrbHUDModel: Sendable {
    var state: RecordingState = .idle
    var orbAudio = LiquidOrbAudio()
    var duration: TimeInterval = 0
    var liveTranscript: String = ""
    var activeModeName: String?
}

struct OrbHUDView: View {
    let model: OrbHUDModel

    private var orbState: LiquidOrbState {
        switch model.state {
        case .recording, .processing: return .thinking
        default: return .idle
        }
    }

    private var statusTitle: String {
        switch model.state {
        case .recording: return "Listening"
        case .processing:
            if let activeModeName = model.activeModeName {
                return "Formatting (\(activeModeName))"
            }
            return "Transcribing"
        default: return "Transcri"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            LiquidOrbView(state: orbState, audio: model.orbAudio)
                .frame(width: 52, height: 52)
                .clipShape(Circle())
                .shadow(color: Color.purple.opacity(0.35), radius: 10)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(statusTitle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)

                    if let activeModeName = model.activeModeName, model.state == .recording {
                        Text(activeModeName)
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundColor(OrbTheme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule()
                                    .fill(OrbTheme.accent.opacity(0.18))
                            )
                    }

                    Spacer(minLength: 4)

                    if model.state == .recording {
                        Text(formatDuration(model.duration))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }

                if model.state == .recording {
                    if !model.liveTranscript.isEmpty {
                        Text(model.liveTranscript)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundColor(.primary.opacity(0.94))
                            .lineLimit(8)
                            .truncationMode(.head)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text("Speak now · esc to cancel")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary.opacity(0.75))
                    }
                } else {
                    Text(model.activeModeName != nil ? "Applying AI mode…" : "Processing speech…")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(OrbTheme.glassBorder, lineWidth: 1.05)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

@MainActor
final class OrbHUDWindowController: Sendable {
    static let shared = OrbHUDWindowController()

    private let model = OrbHUDModel()
    private var panel: NSPanel?
    private var hostingView: NSHostingView<OrbHUDView>?
    private var isVisible = false

    private let compactWidth: CGFloat = 280
    private let expandedWidth: CGFloat = 430
    private let minHeight: CGFloat = 76
    private let maxHeight: CGFloat = 220

    func update(
        state: RecordingState,
        orbAudio: LiquidOrbAudio,
        duration: TimeInterval,
        liveTranscript: String,
        activeModeName: String?
    ) {
        model.state = state
        model.orbAudio = orbAudio
        model.duration = duration
        model.liveTranscript = liveTranscript
        model.activeModeName = activeModeName

        switch state {
        case .recording, .processing:
            showOrUpdate(state: state, liveTranscript: liveTranscript)
        case .idle, .error:
            dismiss()
        }
    }

    private func targetSize(state: RecordingState, liveTranscript: String) -> NSSize {
        let hasText = !liveTranscript.isEmpty && state == .recording
        let width = hasText ? expandedWidth : compactWidth
        guard hasText else {
            return NSSize(width: width, height: minHeight)
        }
        // Measure exact wrapped text height in the text column (width - padding - orb - spacing)
        let textColumnWidth = width - 96
        let rect = (liveTranscript as NSString).boundingRect(
            with: NSSize(width: textColumnWidth, height: maxHeight),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: NSFont.systemFont(ofSize: 12)]
        )
        let height = min(maxHeight, max(minHeight, ceil(rect.height) + 52))
        return NSSize(width: width, height: height)
    }

    private func showOrUpdate(state: RecordingState, liveTranscript: String) {
        let size = targetSize(state: state, liveTranscript: liveTranscript)

        if let panel {
            let needsResize = abs(panel.frame.width - size.width) > 2 || abs(panel.frame.height - size.height) > 2
            if needsResize {
                positionPanel(panel, size: size, animated: true)
            }
            if !isVisible {
                isVisible = true
                positionPanel(panel, size: size, animated: false)
                panel.orderFrontRegardless()
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.18
                    panel.animator().alphaValue = 1
                }
            }
            return
        }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true

        let hostingView = NSHostingView(rootView: OrbHUDView(model: model))
        hostingView.autoresizingMask = [.width, .height]
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        hostingView.layer?.cornerRadius = 26
        hostingView.layer?.cornerCurve = .continuous
        hostingView.layer?.masksToBounds = true
        panel.contentView = hostingView
        positionPanel(panel, size: size, animated: false)
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            panel.animator().alphaValue = 1
        }

        self.panel = panel
        self.hostingView = hostingView
        self.isVisible = true
    }

    func dismiss() {
        guard isVisible, let panel else { return }
        isVisible = false

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.18
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.isVisible else { return }
                self.panel?.orderOut(nil)
            }
        })
    }

    /// Anchors top-center below the menu bar so height growth expands downward.
    private func positionPanel(_ panel: NSPanel, size: NSSize, animated: Bool) {
        let mouseLocation = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens[0]

        let visibleFrame = screen.visibleFrame
        let x = visibleFrame.midX - size.width / 2
        let y = visibleFrame.maxY - size.height - 10
        let targetFrame = NSRect(x: x, y: y, width: size.width, height: size.height)
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.16
                panel.animator().setFrame(targetFrame, display: true)
            }
        } else {
            panel.setFrame(targetFrame, display: true)
        }
    }
}
