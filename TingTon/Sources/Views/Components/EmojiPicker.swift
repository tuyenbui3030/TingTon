import SwiftUI

struct EmojiPicker: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss

    static let emojis: [String] = [
        "💧", "🚶", "👀", "🧘", "☕", "🧑‍💻", "🍜", "🏁", "🛎️", "💊",
        "📞", "🧹", "🐶", "🌱", "📚", "🏃", "🦷", "🧴", "☀️", "🌙",
        "📦", "💸", "🎂", "🧾", "🛒", "🚿", "🙏", "🎯", "🔔", "✍️"
    ]

    init(selection: Binding<String>) {
        self._selection = selection
    }

    private let columns = [GridItem(.adaptive(minimum: 48), spacing: 8)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(Self.emojis, id: \.self) { e in
                    Button {
                        Haptics.tap()
                        selection = e
                        dismiss()
                    } label: {
                        Text(e)
                            .font(.title)
                            .frame(width: 48, height: 48)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(e == selection ? Theme.accent.opacity(0.25) : Color(.tertiarySystemFill))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
}
