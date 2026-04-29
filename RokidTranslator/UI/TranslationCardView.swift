import SwiftUI

struct TranslationCardView: View {
    let entry: TranslationEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(entry.sourceLang.uppercased(), systemImage: "waveform")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                if !entry.isLocal {
                    Image(systemName: "cloud")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
                Text(entry.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Text(entry.original)
                .font(.body)

            Divider()

            Label(entry.targetLang.uppercased(), systemImage: "text.bubble")
                .font(.caption.bold())
                .foregroundColor(.secondary)
            Text(entry.translated)
                .font(.body)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }
}
