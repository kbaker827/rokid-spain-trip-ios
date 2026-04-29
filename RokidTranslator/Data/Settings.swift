import Foundation

enum LanguagePair: String, CaseIterable, Codable {
    case esEn = "ES_EN"
    case itEn = "IT_EN"

    var displayName: String {
        switch self {
        case .esEn: return "ES ↔ EN"
        case .itEn: return "IT ↔ EN"
        }
    }

    var foreignTag: String {
        switch self {
        case .esEn: return "es"
        case .itEn: return "it"
        }
    }

    func translateDirection(detectedLang: String) -> (source: String, target: String) {
        switch detectedLang {
        case let l where l.hasPrefix("en"): return ("en", foreignTag)
        case let l where l.hasPrefix("es"): return ("es", "en")
        case let l where l.hasPrefix("it"): return ("it", "en")
        default: return (detectedLang, "en")
        }
    }
}

struct TranslatorSettings: Codable {
    var languagePair: LanguagePair = .esEn
    var geminiApiKey: String = ""
    var useCloudTranslation: Bool = true
}

final class SettingsStore: ObservableObject {
    @Published var settings: TranslatorSettings {
        didSet { save() }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: "translator_settings"),
           let decoded = try? JSONDecoder().decode(TranslatorSettings.self, from: data) {
            settings = decoded
        } else {
            settings = TranslatorSettings()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: "translator_settings")
        }
    }
}
