import SwiftUI

struct TodayRow: View {
    let item: TodayItem

    var body: some View {
        HStack(spacing: 12) {
            Text(TimeOfDay(date: item.date).formatted)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .frame(width: 48, alignment: .leading)
            Text(item.reminder.displayTitle)
                .font(.body)
                .lineLimit(2)
            Spacer(minLength: 4)
            ModeBadge(mode: item.mode, reason: item.reason)
        }
        .opacity(item.isPast ? 0.45 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("todayRow_\(item.reminder.title)")
    }
}
