import Foundation

enum Recurrence: Codable, Hashable {
    /// Fires once on that calendar day at `Reminder.time`.
    case once(day: Date)
    case daily
    /// Empty set = never fires.
    case weekly(days: Set<Weekday>)
    /// From `Reminder.time` to `until` (inclusive) every `minutes` (min 5) on `days`.
    case interval(minutes: Int, until: TimeOfDay, days: Set<Weekday>)

    var displayName: String {
        switch self {
        case .once(let day):
            let comps = Calendar.current.dateComponents([.day, .month], from: day)
            return "Một lần · \(comps.day ?? 0)/\(comps.month ?? 0)"
        case .daily:
            return "Mỗi ngày"
        case .weekly(let days):
            return Recurrence.daysName(days)
        case .interval(let minutes, let until, let days):
            let base = "Mỗi \(minutes) phút → \(until.formatted)"
            if days.count == 7 { return base }
            return base + " · " + Recurrence.daysName(days)
        }
    }

    var isRepeating: Bool {
        if case .once = self { return false }
        return true
    }

    static func daysName(_ days: Set<Weekday>) -> String {
        if days.isEmpty { return "Chưa chọn ngày" }
        if days.count == 7 { return "Mỗi ngày" }
        if days == Weekday.workdays { return "T2–T6" }
        if days == Weekday.weekend { return "Cuối tuần" }
        return days.sorted().map { $0.shortName }.joined(separator: ", ")
    }
}
