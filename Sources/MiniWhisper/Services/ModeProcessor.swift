import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum AppleIntelligenceService {
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return SystemLanguageModel.default.availability == .available
        }
        #endif
        return false
    }

    static var availabilityDescription: String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return "Ready on-device"
            case .unavailable(.deviceNotEligible):
                return "Device not eligible for Apple Intelligence"
            case .unavailable(.appleIntelligenceNotEnabled):
                return "Enable Apple Intelligence in System Settings"
            case .unavailable(.modelNotReady):
                return "Apple Intelligence model is still downloading"
            case .unavailable:
                return "Apple Intelligence currently unavailable"
            }
        }
        #endif
        return "Requires macOS 26+"
    }

    static func generate(systemPrompt: String, userText: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            guard SystemLanguageModel.default.availability == .available else {
                throw ModeProcessorError.serverError(0, availabilityDescription)
            }
            let session = LanguageModelSession(instructions: systemPrompt)
            let response = try await session.respond(to: userText)
            let cleaned = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else {
                throw ModeProcessorError.emptyResponse
            }
            return cleaned
        }
        #endif
        throw ModeProcessorError.serverError(0, "Apple Intelligence requires macOS 26+")
    }
}

enum ModeProcessorError: LocalizedError {
    case notConfigured
    case invalidURL
    case serverError(Int, String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Mode LLM endpoint or model is not configured"
        case .invalidURL: return "Invalid Mode LLM URL"
        case .serverError(let code, let message): return "Mode LLM error (HTTP \(code)): \(message)"
        case .emptyResponse: return "Mode LLM returned an empty response"
        }
    }
}

@MainActor
final class ModeProcessor: Sendable {
    func apply(text: String, profile: ModeProfile, settings: ModesSettings) async throws -> String {
        let prompt = profile.systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return text }

        if settings.effectiveBackend == .appleIntelligence {
            return try await AppleIntelligenceService.generate(systemPrompt: prompt, userText: text)
        }

        let base = settings.llmBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = settings.llmModel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !base.isEmpty, !model.isEmpty else {
            throw ModeProcessorError.notConfigured
        }

        let trimmedBase = base.hasSuffix("/") ? String(base.dropLast()) : base
        let isOpenAICompatible = trimmedBase.hasSuffix("/v1")
            || trimmedBase.hasSuffix("/chat/completions")
            || !(settings.llmApiKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        let endpointString: String
        if trimmedBase.hasSuffix("/chat/completions") || trimmedBase.hasSuffix("/api/chat") {
            endpointString = trimmedBase
        } else if isOpenAICompatible {
            endpointString = trimmedBase.hasSuffix("/v1")
                ? "\(trimmedBase)/chat/completions"
                : "\(trimmedBase)/v1/chat/completions"
        } else {
            endpointString = "\(trimmedBase)/api/chat"
        }

        guard let url = URL(string: endpointString) else {
            throw ModeProcessorError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = max(5, settings.requestTimeoutSeconds)

        if let apiKey = settings.llmApiKey?.trimmingCharacters(in: .whitespacesAndNewlines),
           !apiKey.isEmpty {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        let payload: [String: Any] = [
            "model": model,
            "stream": false,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": prompt],
                ["role": "user", "content": text]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ModeProcessorError.serverError(0, "Invalid response")
        }
        guard (200...299).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw ModeProcessorError.serverError(http.statusCode, body)
        }

        let extracted: String?
        if let openAI = try? JSONDecoder().decode(OpenAIChatResponse.self, from: data),
           let content = openAI.choices.first?.message.content {
            extracted = content
        } else if let ollama = try? JSONDecoder().decode(OllamaChatResponse.self, from: data) {
            extracted = ollama.message.content
        } else {
            extracted = nil
        }

        let cleaned = (extracted ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw ModeProcessorError.emptyResponse
        }
        return cleaned
    }
}

private struct OpenAIChatResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable { let content: String }
        let message: Message
    }
    let choices: [Choice]
}

private struct OllamaChatResponse: Decodable {
    struct Message: Decodable { let content: String }
    let message: Message
}
