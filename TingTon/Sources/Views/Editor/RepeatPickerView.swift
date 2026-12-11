import SwiftUI

enum RepeatKind: String, CaseIterable, Identifiable {
    case once, daily, workdays, weekend, custom, interval
    var id: String { rawValue }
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
            kind = Self.kind(for: days)
        case .interval(let minutes, let until, let days):
            kind = .interval
            intervalMinutes = minutes
            intervalUntil = until
            intervalDays = days
        }
    }

    static func kind(for days: Set<Weekday>) -> RepeatKind {
        if days.count == 7 { return .daily }
        if days == Weekday.workdays { return .workdays }
        if days == Weekday.weekend { return .weekend }
        return .custom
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

    /// Days the current draft fires on (empty for a one-off reminder).
    var effectiveDays: Set<Weekday> {
        switch kind {
        case .once: return []
        case .daily: return Set(Weekday.allCases)
        case .workdays: return Weekday.workdays
        case .weekend: return Weekday.weekend
        case .custom: return customDays
        case .interval: return intervalDays
        }
    }

    /// Applies a weekday set, keeping interval mode if it is on.
    mutating func setDays(_ days: Set<Weekday>) {
        if kind == .interval {
            intervalDays = days
        } else {
            customDays = days
            kind = Self.kind(for: days)
        }
    }
}

/// Clock-style "Lặp lại" screen.
struct RepeatPickerView: View {
    @Binding var draft: RecurrenceDraft

    private let presets: [(title: String, days: Set<Weekday>)] = [
        ("Mỗi ngày", Set(Weekday.allCases)),
        ("Ngày làm việc", Weekday.workdays),
        ("Cuối tuần", Weekday.weekend)
    ]

    var body: some View {
        List {
            Section {
                checkRow("Không lặp lại", on: draft.kind == .once) {
                    draft.kind = .once
                }
                if draft.kind == .once {
                    DatePicker("Ngày", selection: $draft.onceDate, displayedComponents: .date)
                }
                ForEach(presets, id: \.title) { preset in
                    checkRow(preset.title, on: draft.kind != .once && draft.effectiveDays == preset.days) {
                        draft.setDays(preset.days)
                    }
                }
            }

            Section {
                ForEach(Weekday.mondayFirst) { day in
                    checkRow(day.fullName, on: draft.effectiveDays.contains(day)) {
                        var days = draft.effectiveDays
                        if days.contains(day) { days.remove(day) } else { days.insert(day) }
                        draft.setDays(days)
                    }
                    .accessibilityIdentifier("weekday_\(day.shortName)")
                }
            } footer: {
                if draft.kind != .once && draft.effectiveDays.isEmpty {
                    Text("Chọn ít nhất một ngày.")
                }
            }

            Section {
                Toggle("Nhắc liên tục", isOn: Binding(
                    get: { draft.kind == .interval },
                    set: { on in
                        if on {
                            let days = draft.effectiveDays
                            draft.intervalDays = days.isEmpty ? Weekday.workdays : days
                            draft.kind = .interval
                        } else {
                            draft.customDays = draft.intervalDays
                            draft.kind = RecurrenceDraft.kind(for: draft.intervalDays)
                        }
                    }
                ))
                if draft.kind == .interval {
                    Stepper(value: $draft.intervalMinutes, in: 5...240, step: 5) {
                        Text("Mỗi \(draft.intervalMinutes) phút")
                    }
                    DatePicker("Đến", selection: timeBinding($draft.intervalUntil), displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Nhắc liên tục")
            } footer: {
                Text("Nhắc lặp lại từ giờ đã chọn đến giờ kết thúc.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Lặp lại")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func checkRow(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack {
                Text(title).foregroundColor(.primary)
                Spacer()
                if on {
                    Image(systemName: "checkmark").foregroundColor(.accentColor)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
