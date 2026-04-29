import Foundation

final class GeminiTranslator {
    private var apiKey: String

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func updateApiKey(_ key: String) {
        apiKey = key
    }

    func translate(text: String, sourceLang: String, targetLang: String) async throws -> String {
        guard !apiKey.isBlank else { throw TranslationError.noApiKey }

        let sourceName = langName(sourceLang)
        let targetName = langName(targetLang)

        let prompt = """
Translate the following \(sourceName) text to \(targetName). \
Return ONLY the translation, nothing else. No explanations, no notes.

Text: \(text)
"""
        return try await callGemini(prompt: prompt)
    }

    private func callGemini(prompt: String) async throws -> String {
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=\(apiKey)"
        guard let url = URL(string: endpoint) else { throw TranslationError.networkError }

        let body: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": ["temperature": 0.3, "maxOutputTokens": 256]
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        req.timeoutInterval = 15

        let (data, _) = try await URLSession.shared.data(for: req)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let text = parts.first?["text"] as? String else {
            throw TranslationError.parseError
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func langName(_ code: String) -> String {
        switch code {
        case let c where c.hasPrefix("es"): return "Spanish"
        case let c where c.hasPrefix("it"): return "Italian"
        default: return "English"
        }
    }
}

enum TranslationError: LocalizedError {
    case noApiKey
    case networkError
    case parseError

    var errorDescription: String? {
        switch self {
        case .noApiKey: return "Gemini API key not configured"
        case .networkError: return "Network error"
        case .parseError: return "Failed to parse translation response"
        }
    }
}

private extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespaces).isEmpty }
}
