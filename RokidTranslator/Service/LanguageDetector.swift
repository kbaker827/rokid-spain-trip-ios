import Foundation
import NaturalLanguage

enum LanguageDetector {
    static func detect(_ text: String) -> String {
        // Use NLLanguageRecognizer for best accuracy
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        if let dominant = recognizer.dominantLanguage {
            let code = dominant.rawValue
            if code.hasPrefix("es") { return "es" }
            if code.hasPrefix("it") { return "it" }
            if code.hasPrefix("en") { return "en" }
        }
        return heuristicDetect(text)
    }

    private static func heuristicDetect(_ text: String) -> String {
        let lower = text.lowercased()

        if lower.contains("ñ") || lower.contains("¿") || lower.contains("¡") { return "es" }

        let words = lower.components(separatedBy: .whitespaces)

        let esWords: Set<String> = ["el","la","los","las","de","del","en","que","es","un","una",
                                     "por","con","no","se","su","para","como","pero","más","este",
                                     "ya","muy","también","fue","ser","hay","todo","está","son",
                                     "hola","gracias","bueno","bien"]
        let itWords: Set<String> = ["il","lo","la","le","gli","di","del","che","è","un","una",
                                     "per","con","non","si","suo","come","ma","più","questo",
                                     "già","molto","anche","stato","essere","sono","tutto",
                                     "ciao","grazie","buono","bene","dove","quanto"]
        let enWords: Set<String> = ["the","is","are","was","were","have","has","had","do","does",
                                     "will","would","could","should","can","this","that",
                                     "hello","thanks","good","well","please","yes","no"]

        var es = 0, it = 0, en = 0
        for w in words {
            let clean = w.components(separatedBy: .punctuationCharacters).joined()
            if esWords.contains(clean) { es += 1 }
            if itWords.contains(clean) { it += 1 }
            if enWords.contains(clean) { en += 1 }
        }

        if es > it && es > en { return "es" }
        if it > es && it > en { return "it" }
        return "en"
    }
}
