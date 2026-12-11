import SwiftUI

enum RepeatKind: String, CaseIterable, Identifiable {
    case once, daily, workdays, weekend, custom, interval
    var id: String { rawValue }

    var title: String {
        switch self {
        case .once: return "Một lần"
        case .daily: return "Mỗi ngày"
        case .workdays: return "Ngày làm việc"
        case .weekend: return "Cuối tuần"
        case .custom: return "Tuỳ chọn ngày"
        case .interval: return "Mỗi N phút"
        }
    }
}

/// Editable form of a `Recurrence`; keeps every branch's values so switching kinds doesn't lose input.
struct RecurrenceDraft: Equatable {
    var kind: RepeatKind = .daily
    var onceDate: Date = Date()
    var customDays: Set<Weekday> = Weekday.workdays
    var intervalMinutes: Int = 60
    var intervalUntil: TimeOfDay = TimeOfDay(hour: 17, minute: 0)
    var intervalDays: Set<Weekday> = Weekday.workdays

    init() {}

    init(from recurrence: Recurrence) {
        switch recurrence {
        case .once(let day):
            kind = .once
            onceDate = day
        case .daily:
            kind = .daily
        case .weekly(let days):
            customDays = days
            if days == Weekday.workdays {
                kind = .workdays
            } else if days == Weekday.weekend {
                kind = .weekend
            } else if days.count == 7 {
                kind = .daily
            } else {
                kind = .custom
            }
        case .interval(let minutes, let until, let days):
            kind = .interval
            intervalMinutes = minutes
            intervalUntil = until
            intervalDays = days
        }
    }

    var recurrence: Recurrence {
        switch kind {
        case .once: return .once(day: Calendar.current.startOfDay(for: onceDate))
        case .daily: return .daily
        case .workdays: return .weekly(days: Weekday.workdays)
        case .weekend: return .weekly(days: Weekday.weekend)
        case .custom: return .weekly(days: customDays)
        case .interval: return .interval(minutes: intervalMinutes, until: intervalUntil, days: intervalDays)
        }
    }
}

struct RecurrenceEditor: View {
    @Binding var draft: RecurrenceDraft

    var body: some View {
        Picker("Lặp lại", selection: $draft.kind) {
            ForEach(RepeatKind.allCases) { kind in
                Text(kind.title).tag(kind)
            }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("repeatPicker")

        switch draft.kind {
        case .once:
            DatePicker("Ngày", selection: $draft.onceDate, displayedComponents: .date)
        case .custom:
            WeekdayChips(selection: $draft.customDays)
                .padding(.vertical, 4)
            if draft.customDays.isEmpty {
                Text("Chọn ít nhất một ngày, không thì tôi nhắc ai?")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        case .interval:
            Stepper(value: $draft.intervalMinutes, in: 5...240, step: 5) {
                Text("Mỗi \(draft.intervalMinutes) phút")
            }
            DatePicker("Đến lúc", selection: timeBinding($draft.intervalUntil), displayedComponents: .hourAndMinute)
            WeekdayChips(selection: $draft.intervalDays)
                .padding(.vertical, 4)
        case .daily, .workdays, .weekend:
            EmptyView()
        }
    }
}
