import Foundation
import Translation

struct TranslationEntry: Identifiable {
    let id = UUID()
    let original: String
    let translated: String
    let sourceLang: String
    let targetLang: String
    let isLocal: Bool
    let timestamp = Date()
}

@MainActor
final class TranslatorViewModel: ObservableObject {
    @Published var entries: [TranslationEntry] = []
    @Published var partialText = ""
    @Published var statusText = "Tap to start"
    @Published var isListening = false
    @Published var glassesConnected = false
    @Published var glassesClientCount = 0

    let settingsStore: SettingsStore

    private let speechService = SpeechService()
    private let geminiTranslator: GeminiTranslator
    private let glassesServer = GlassesServer()

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore
        self.geminiTranslator = GeminiTranslator(apiKey: settingsStore.settings.geminiApiKey)
        setupGlassesServer()
        setupSpeech()
        updateSpeechLocale()
    }

    private func setupGlassesServer() {
        glassesServer.onClientConnected = { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                glassesClientCount = glassesServer.clientCount
                glassesConnected = true
            }
        }
        glassesServer.onClientDisconnected = { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                glassesClientCount = glassesServer.clientCount
                glassesConnected = glassesClientCount > 0
            }
        }
        glassesServer.start()
    }

    private func setupSpeech() {
        speechService.onPartialResult = { [weak self] text in
            Task { @MainActor [weak self] in
                self?.partialText = text
                self?.glassesServer.broadcastPartial(text)
            }
        }
        speechService.onFinalResult = { [weak self] text in
            Task { @MainActor [weak self] in
                self?.partialText = ""
                await self?.processTranscript(text)
            }
        }
        speechService.onError = { [weak self] error in
            Task { @MainActor [weak self] in
                self?.statusText = "STT: \(error)"
            }
        }
        speechService.onListeningStateChanged = { [weak self] listening in
            Task { @MainActor [weak self] in
                self?.isListening = listening
                if listening { self?.statusText = "Listening..." }
            }
        }
    }

    private func updateSpeechLocale() {
        let tag = settingsStore.settings.languagePair.foreignTag
        let locale = tag == "es" ? "es-ES" : "it-IT"
        speechService.setLocale(locale)
    }

    // MARK: - Controls

    func toggleListening() {
        speechService.requestPermission { [weak self] granted in
            guard granted else {
                self?.statusText = "Mic permission denied"
                return
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if isListening { speechService.stopListening() }
                else { speechService.startListening() }
            }
        }
    }

    func applySettings() {
        geminiTranslator.updateApiKey(settingsStore.settings.geminiApiKey)
        updateSpeechLocale()
    }

    func clearHistory() { entries.removeAll() }

    // MARK: - Translation pipeline

    private func processTranscript(_ transcript: String) async {
        guard !transcript.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        glassesServer.broadcastStatus("Translating...")
        statusText = "Translating..."

        let pair = settingsStore.settings.languagePair
        let detected = LanguageDetector.detect(transcript)
        let (sourceLang, targetLang) = pair.translateDirection(detectedLang: detected)

        // Local translation (Apple Translation.framework, iOS 17.4+)
        var localResult: String? = nil
        if #available(iOS 17.4, *) {
            localResult = try? await AppleTranslator().translate(text: transcript, sourceLang: sourceLang, targetLang: targetLang)
        }

        if let local = localResult {
            let entry = TranslationEntry(original: transcript, translated: local,
                                         sourceLang: sourceLang, targetLang: targetLang, isLocal: true)
            entries.insert(entry, at: 0)
            glassesServer.broadcastTranslation(original: transcript, translated: local, sourceLang: sourceLang, targetLang: targetLang)
        }

        // Cloud translation (Gemini) for higher quality
        if settingsStore.settings.useCloudTranslation && !settingsStore.settings.geminiApiKey.isEmpty {
            if let cloud = try? await geminiTranslator.translate(text: transcript, sourceLang: sourceLang, targetLang: targetLang),
               cloud != localResult {
                let entry = TranslationEntry(original: transcript, translated: cloud,
                                             sourceLang: sourceLang, targetLang: targetLang, isLocal: false)
                entries.insert(entry, at: 0)
                glassesServer.broadcastTranslation(original: transcript, translated: cloud, sourceLang: sourceLang, targetLang: targetLang)
            }
        }

        if localResult == nil && settingsStore.settings.geminiApiKey.isEmpty {
            statusText = "No translation available — configure Gemini key"
        } else {
            statusText = "Listening..."
        }
    }
}
