import Foundation
import os.log

private let log = Logger(subsystem: Logger.subsystem, category: "HidMicRemapper")

/// Remaps the hardware Mac Microphone / Dictation key (HID Consumer Voice Command
/// 0xC000000CF) to F18 (0x70000006D) via `hidutil` so macOS's built-in Dictation
/// popup never intercepts it before MiniWhisper's event tap.
final class HidMicRemapper: @unchecked Sendable {
    static let shared = HidMicRemapper()

    private let lock = NSLock()
    private var isEnabled = false

    private init() {}

    func sync(enabled: Bool) {
        if enabled {
            enable()
        } else {
            disable()
        }
    }

    func enable() {
        lock.lock()
        let alreadyEnabled = isEnabled
        isEnabled = true
        lock.unlock()

        guard !alreadyEnabled else { return }

        let payload = #"{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0xC000000CF,"HIDKeyboardModifierMappingDst":0x70000006D}]}"#
        runHidUtil(args: ["property", "--set", payload], actionName: "enable")
    }

    func disable() {
        lock.lock()
        let wasEnabled = isEnabled
        isEnabled = false
        lock.unlock()

        guard wasEnabled else { return }

        runHidUtil(args: ["property", "--set", #"{"UserKeyMapping":[]}"#], actionName: "disable")
    }

    private func runHidUtil(args: [String], actionName: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
            process.arguments = args
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
                process.waitUntilExit()
                if process.terminationStatus == 0 {
                    log.info("hidutil \(actionName) succeeded")
                } else {
                    log.error("hidutil \(actionName) exited with status \(process.terminationStatus)")
                }
            } catch {
                log.error("Failed to run hidutil \(actionName): \(error.localizedDescription)")
            }
        }
    }
}
