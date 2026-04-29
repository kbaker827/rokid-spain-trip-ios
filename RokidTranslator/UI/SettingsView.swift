import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: SettingsStore
    var onApply: () -> Void = {}

    var body: some View {
        Form {
            Section("Language Pair") {
                Picker("Pair", selection: $store.settings.languagePair) {
                    ForEach(LanguagePair.allCases, id: \.self) { pair in
                        Text(pair.displayName).tag(pair)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Cloud Translation (Gemini)") {
                Toggle("Use Cloud Translation", isOn: $store.settings.useCloudTranslation)
                SecureField("Gemini API Key", text: $store.settings.geminiApiKey)
                    .textContentType(.password)
                Text("Cloud translation (Gemini) provides higher quality results. Local translation (Apple, iOS 17.4+) runs offline.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("Settings")
        .onDisappear { onApply() }
    }
}
