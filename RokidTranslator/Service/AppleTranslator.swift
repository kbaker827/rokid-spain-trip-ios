import Foundation
import Translation

@available(iOS 17.4, *)
final class AppleTranslator {
    private var sessions: [String: TranslationSession] = [:]

    func translate(text: String, sourceLang: String, targetLang: String) async throws -> String {
        let config = TranslationSession.Configuration(
            source: Locale.Language(identifier: sourceLang),
            target: Locale.Language(identifier: targetLang)
        )
        let session = TranslationSession(configuration: config)
        let response = try await session.translate(text)
        return response.targetText
    }
}

// Fallback for iOS < 17.4 — caller uses Gemini only
final class AppleTranslatorUnavailable {
    func translate(text: String, sourceLang: String, targetLang: String) async throws -> String {
        throw TranslationError.networkError
    }
}
