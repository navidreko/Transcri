import Foundation
import Observation

struct CuratedLocalModel: Identifiable, Hashable, Sendable {
    let id: String // e.g. "qwen2.5:1.5b"
    let displayName: String
    let sizeLabel: String
    let speedLabel: String
    let summary: String

    static let recommended: [CuratedLocalModel] = [
        CuratedLocalModel(
            id: "gemma3:1b",
            displayName: "Gemma 3 1B",
            sizeLabel: "815 MB",
            speedLabel: "Ultra-fast",
            summary: "Instant punctuation cleanup & short formatting"
        ),
        CuratedLocalModel(
            id: "qwen2.5:1.5b",
            displayName: "Qwen 2.5 1.5B",
            sizeLabel: "986 MB",
            speedLabel: "Very fast",
            summary: "Strong German & English rewriting on Apple Silicon"
        ),
        CuratedLocalModel(
            id: "llama3.2:1b",
            displayName: "Llama 3.2 1B",
            sizeLabel: "1.3 GB",
            speedLabel: "Ultra-fast",
            summary: "Lightweight all-rounder for quick bullet points"
        ),
        CuratedLocalModel(
            id: "llama3.2:3b",
            displayName: "Llama 3.2 3B",
            sizeLabel: "2.0 GB",
            speedLabel: "Fast",
            summary: "Great quality for polished emails & rewrites"
        ),
        CuratedLocalModel(
            id: "gemma3:4b",
            displayName: "Gemma 3 4B",
            sizeLabel: "3.3 GB",
            speedLabel: "Balanced",
            summary: "Highest local quality for complex custom prompts"
        ),
    ]
}

@Observable
@MainActor
final class LocalLLMManager: Sendable {
    var isServerReachable = false
    var isChecking = false
    var installedModels: Set<String> = []
    var downloadingModel: String?
    var downloadProgress: Double = 0
    var downloadStatus: String = ""
    var lastError: String?

    private var pullTask: Task<Void, Never>?

    func isInstalled(_ modelId: String) -> Bool {
        installedModels.contains(modelId) || installedModels.contains("\(modelId):latest")
    }

    func refresh(baseURL: String) async {
        let base = normalizedBase(baseURL)
        guard let url = URL(string: "\(base)/api/tags") else {
            isServerReachable = false
            return
        }

        isChecking = true
        defer { isChecking = false }

        var request = URLRequest(url: url)
        request.timeoutInterval = 2.5

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                isServerReachable = false
                return
            }
            let decoded = try JSONDecoder().decode(OllamaTagsResponse.self, from: data)
            installedModels = Set(decoded.models.map(\.name))
            isServerReachable = true
            lastError = nil
        } catch {
            isServerReachable = false
        }
    }

    func pullModel(_ modelId: String, baseURL: String, onComplete: (@MainActor () -> Void)? = nil) {
        pullTask?.cancel()
        downloadingModel = modelId
        downloadProgress = 0
        downloadStatus = "Starting download…"
        lastError = nil

        let base = normalizedBase(baseURL)
        pullTask = Task { [weak self] in
            guard let self else { return }
            defer {
                self.downloadingModel = nil
            }

            guard let url = URL(string: "\(base)/api/pull") else {
                self.lastError = "Invalid Ollama URL"
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 3600
            request.httpBody = try? JSONSerialization.data(withJSONObject: [
                "name": modelId,
                "stream": true
            ])

            do {
                let (bytes, response) = try await URLSession.shared.bytes(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    self.lastError = "Ollama server refused pull request"
                    return
                }

                for try await line in bytes.lines {
                    if Task.isCancelled { return }
                    guard let data = line.data(using: .utf8),
                          let chunk = try? JSONDecoder().decode(OllamaPullChunk.self, from: data) else {
                        continue
                    }
                    if let err = chunk.error {
                        self.lastError = err
                        return
                    }
                    if let status = chunk.status {
                        self.downloadStatus = status
                    }
                    if let total = chunk.total, total > 0, let completed = chunk.completed {
                        self.downloadProgress = min(1.0, max(0.0, Double(completed) / Double(total)))
                    }
                }

                self.downloadProgress = 1.0
                self.downloadStatus = "Installed"
                await self.refresh(baseURL: baseURL)
                onComplete?()
            } catch {
                if !Task.isCancelled {
                    self.lastError = error.localizedDescription
                }
            }
        }
    }

    func cancelPull() {
        pullTask?.cancel()
        pullTask = nil
        downloadingModel = nil
        downloadProgress = 0
        downloadStatus = ""
    }

    private func normalizedBase(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "http://localhost:11434" : trimmed
        return base.hasSuffix("/") ? String(base.dropLast()) : base
    }
}

private struct OllamaTagsResponse: Decodable {
    struct ModelEntry: Decodable {
        let name: String
    }
    let models: [ModelEntry]
}

private struct OllamaPullChunk: Decodable {
    let status: String?
    let total: Int64?
    let completed: Int64?
    let error: String?
}
