import Foundation

struct ModeProfile: Codable, Identifiable, Equatable, Hashable, Sendable {
    var id: UUID
    var name: String
    var systemPrompt: String
    var enabled: Bool
    var builtIn: Bool

    var isRaw: Bool {
        systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    init(
        id: UUID = UUID(),
        name: String,
        systemPrompt: String,
        enabled: Bool = true,
        builtIn: Bool = false
    ) {
        self.id = id
        self.name = name
        self.systemPrompt = systemPrompt
        self.enabled = enabled
        self.builtIn = builtIn
    }
}

enum ModeLLMBackend: String, Codable, Sendable {
    case appleIntelligence
    case customEndpoint
}

struct ModesSettings: Codable, Equatable, Sendable {
    var enabled: Bool
    var llmBaseURL: String
    var activeProfileId: UUID
    var profiles: [ModeProfile]
    var fallbackToRawOnError: Bool
    var requestTimeoutSeconds: Double
    var llmModel: String
    var llmApiKey: String?
    var backend: ModeLLMBackend?

    var effectiveBackend: ModeLLMBackend {
        if let backend { return backend }
        if !llmModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .customEndpoint
        }
        return AppleIntelligenceService.isAvailable ? .appleIntelligence : .customEndpoint
    }

    var activeProfile: ModeProfile? {
        profiles.first(where: { $0.id == activeProfileId }) ?? profiles.first
    }

    var isLLMConfigured: Bool {
        switch effectiveBackend {
        case .appleIntelligence:
            return AppleIntelligenceService.isAvailable
        case .customEndpoint:
            return !llmBaseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !llmModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private static let storageKey = "ModesSettings"

    static func defaultProfiles() -> [ModeProfile] {
        let rawId = UUID(uuidString: "841EB4C0-D53E-4D32-8230-FF784AA044E7")!
        let cleanId = UUID(uuidString: "A384BB8A-0A74-4FE7-8B18-C79B2907758E")!
        let emailId = UUID(uuidString: "37476555-F098-4721-BC66-7973BE356623")!
        let bulletsId = UUID(uuidString: "2540E828-4244-4A0F-BEB5-BF431E32E960")!
        return [
            ModeProfile(
                id: rawId,
                name: "Raw",
                systemPrompt: "",
                enabled: true,
                builtIn: true
            ),
            ModeProfile(
                id: cleanId,
                name: "Clean Up",
                systemPrompt: "You receive a raw voice transcription. Fix punctuation, capitalization, and obvious speech-to-text errors. Keep the original language, meaning, and wording as close as possible. Do not add new information. Respond with only the cleaned-up text.",
                enabled: true,
                builtIn: true
            ),
            ModeProfile(
                id: emailId,
                name: "Email",
                systemPrompt: "Rewrite the following voice transcription as a polite, concise email body in the same language as the input. Keep the intent. Omit a greeting and signature unless explicitly spoken. Respond with only the email body.",
                enabled: true,
                builtIn: true
            ),
            ModeProfile(
                id: bulletsId,
                name: "Bullet Points",
                systemPrompt: "Turn the following voice transcription into a short bullet-point list in the same language as the input. Each bullet should be one line. Respond with only the bullet list, no intro.",
                enabled: true,
                builtIn: true
            ),
        ]
    }

    static func `default`() -> ModesSettings {
        let profiles = defaultProfiles()
        return ModesSettings(
            enabled: false,
            llmBaseURL: "http://localhost:11434",
            activeProfileId: profiles[0].id,
            profiles: profiles,
            fallbackToRawOnError: true,
            requestTimeoutSeconds: 15,
            llmModel: "",
            llmApiKey: nil,
            backend: AppleIntelligenceService.isAvailable ? .appleIntelligence : .customEndpoint
        )
    }

    static func load() -> ModesSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(ModesSettings.self, from: data) else {
            return .default()
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}
