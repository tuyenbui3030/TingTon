import SwiftUI

struct ModeBadge: View {
    let mode: NotificationMode
    let reason: OverrideReason?

    init(mode: NotificationMode, reason: OverrideReason? = nil) {
        self.mode = mode
        self.reason = reason
    }

    var body: some View {
        let color = Theme.color(for: mode)
        Text("\(mode.emoji) \(reason?.label ?? mode.title)")
            .font(.caption2.weight(.semibold))
            .foregroundColor(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
            .lineLimit(1)
    }
}
