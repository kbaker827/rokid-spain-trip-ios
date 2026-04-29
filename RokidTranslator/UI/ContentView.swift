import SwiftUI

struct ContentView: View {
    @StateObject private var settingsStore = SettingsStore()
    @StateObject private var vm: TranslatorViewModel

    init() {
        let ss = SettingsStore()
        _settingsStore = StateObject(wrappedValue: ss)
        _vm = StateObject(wrappedValue: TranslatorViewModel(settingsStore: ss))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                statusBar

                ScrollView {
                    LazyVStack(spacing: 12) {
                        if !vm.partialText.isEmpty {
                            PartialTextView(text: vm.partialText)
                        }
                        ForEach(vm.entries) { entry in
                            TranslationCardView(entry: entry)
                                .padding(.horizontal)
                        }
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 120)
                }

                Spacer()
                micButton
            }
            .navigationTitle("Rokid Translator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    glassesIndicator
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        SettingsView(store: settingsStore, onApply: vm.applySettings)
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
        }
    }

    private var statusBar: some View {
        HStack {
            Text(vm.statusText)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(settingsStore.settings.languagePair.displayName)
                .font(.caption.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.accentColor.opacity(0.15))
                .clipShape(Capsule())
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
    }

    private var micButton: some View {
        VStack {
            Spacer()
            Button(action: vm.toggleListening) {
                ZStack {
                    Circle()
                        .fill(vm.isListening ? Color.red : Color.accentColor)
                        .frame(width: 72, height: 72)
                        .shadow(radius: vm.isListening ? 8 : 4)
                        .scaleEffect(vm.isListening ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true),
                                   value: vm.isListening)
                    Image(systemName: vm.isListening ? "stop.fill" : "mic.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.white)
                }
            }
            .padding(.bottom, 30)
        }
        .frame(height: 110)
    }

    private var glassesIndicator: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(vm.glassesConnected ? Color.green : Color.gray)
                .frame(width: 8, height: 8)
            Text(vm.glassesConnected ? "\(vm.glassesClientCount) glasses" : "No glasses")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct PartialTextView: View {
    let text: String

    var body: some View {
        HStack {
            Image(systemName: "waveform")
                .foregroundColor(.accentColor)
            Text(text)
                .font(.body)
                .foregroundColor(.secondary)
                .italic()
            Spacer()
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}
