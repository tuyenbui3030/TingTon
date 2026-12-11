import SwiftUI

struct SilencePill: View {
    let silencedUntil: Date?
    let onSilence: () -> Void
    let onResume: () -> Void

    var body: some View {
        HStack {
            Button {
                if silencedUntil != nil { onResume() } else { onSilence() }
            } label: {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(silencedUntil != nil ? .white : Theme.silent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        Capsule().fill(silencedUntil != nil ? Theme.silent : Theme.silent.opacity(0.14))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("silenceButton")
            Spacer()
        }
    }

    private var title: String {
        if let until = silencedUntil {
            return "🔕 Đang im tới \(TimeOfDay(date: until).formatted) · Bật lại"
        }
        return "🔕 Im 1 tiếng"
    }
}
