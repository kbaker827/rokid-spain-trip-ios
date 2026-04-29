import Foundation
import Speech
import AVFoundation

final class SpeechService: NSObject {
    private let speechRecognizer: SFSpeechRecognizer
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    var onPartialResult: ((String) -> Void)?
    var onFinalResult: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onListeningStateChanged: ((Bool) -> Void)?

    private var isListening = false
    private var restartTimer: Timer?
    private var locale: Locale

    init(locale: Locale = Locale(identifier: "es-ES")) {
        self.locale = locale
        self.speechRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer()!
        super.init()
    }

    func setLocale(_ identifier: String) {
        locale = Locale(identifier: identifier)
        if isListening { stopListening(); startListening() }
    }

    func requestPermission(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                completion(status == .authorized)
            }
        }
    }

    func startListening() {
        guard !isListening else { return }
        do {
            try beginSession()
        } catch {
            onError?(error.localizedDescription)
        }
    }

    func stopListening() {
        guard isListening else { return }
        restartTimer?.invalidate()
        restartTimer = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
        onListeningStateChanged?(false)
    }

    private func beginSession() throws {
        recognitionTask?.cancel()
        recognitionTask = nil

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let newRecognizer = SFSpeechRecognizer(locale: locale)
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let request = recognitionRequest else { return }
        request.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true
        onListeningStateChanged?(true)

        recognitionTask = (newRecognizer ?? speechRecognizer).recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }

            if let result {
                let text = result.bestTranscription.formattedString
                if result.isFinal {
                    DispatchQueue.main.async { self.onFinalResult?(text) }
                    self.scheduleRestart()
                } else {
                    DispatchQueue.main.async { self.onPartialResult?(text) }
                }
            }

            if let error = error {
                if (error as NSError).code != 301 { // 301 = cancelled
                    DispatchQueue.main.async { self.onError?(error.localizedDescription) }
                }
                self.scheduleRestart()
            }
        }

        // iOS limits recognition to ~60s; restart proactively every 50s
        restartTimer = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in
            self?.restartSession()
        }
    }

    private func scheduleRestart() {
        restartTimer?.invalidate()
        restartTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            self?.restartSession()
        }
    }

    private func restartSession() {
        guard isListening else { return }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            try? self?.beginSession()
        }
    }
}
