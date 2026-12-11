import SwiftUI

struct ReminderRow: View {
    let reminder: Reminder
    let onTap: () -> Void
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onTap) {
                HStack(spacing: 12) {
                    Text(reminder.emoji).font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reminder.title)
                            .font(.body.weight(.medium))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                        Text("\(reminder.time.formatted) · \(reminder.recurrence.displayName)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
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
        .opacity(reminder.enabled ? 1 : 0.55)
    }
}
