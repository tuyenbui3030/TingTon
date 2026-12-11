import SwiftUI

/// Clock-alarm style row: big light time, title, secondary recurrence line, trailing toggle.
struct ReminderRow: View {
    let reminder: Reminder
    let reason: OverrideReason?
    let onTap: () -> Void
    let onToggle: (Bool) -> Void

    private var timeText: String {
        if case .interval(_, let until, _) = reminder.recurrence {
            return "\(reminder.time.formatted)–\(until.formatted)"
        }
        return reminder.time.formatted
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Image(systemName: reminder.symbol)
                        .font(.body)
                        .foregroundColor(Theme.color(for: reminder.category))
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(timeText)
                            .font(.system(size: 44, weight: .light))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundColor(reminder.enabled ? .primary : .secondary)
                        Text(reminder.title)
                            .font(.body)
                            .lineLimit(2)
                            .foregroundColor(reminder.enabled ? .primary : .secondary)
                        detailLine
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reminderRow_\(reminder.title)")

            Toggle(isOn: Binding(get: { reminder.enabled }, set: { onToggle($0) })) {
                Text(reminder.title)
            }
            .labelsHidden()
            .accessibilityIdentifier("reminderToggle_\(reminder.title)")
        }
        .padding(.vertical, 2)
    }

    private var detailLine: some View {
        HStack(spacing: 4) {
            Text(reminder.recurrence.displayName)
            if reminder.notificationMode != .voice {
                Image(systemName: reminder.notificationMode.symbol)
                    .accessibilityLabel(reminder.notificationMode.title)
            }
            if let reason = reason {
                Text("· \(reason.label)")
            }
        }
        .font(.footnote)
        .foregroundColor(.secondary)
        .lineLimit(2)
    }
}
