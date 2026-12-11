import Foundation

enum RecurrenceEngine {
    /// All fire dates of `reminder` in the half-open range (start, end], ascending. Ignores `enabled`.
    static func occurrences(of reminder: Reminder,
                            after start: Date,
                            through end: Date,
                            calendar: Calendar = .current) -> [Date] {
        guard end > start else { return [] }
        var result: [Date] = []
        var day = calendar.startOfDay(for: start)
        let lastDay = calendar.startOfDay(for: end)
        while day <= lastDay {
            for candidate in fireDates(of: reminder, on: day, calendar: calendar)
            where candidate > start && candidate <= end {
                result.append(candidate)
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        result.sort()
        return result
    }

    /// First fire date strictly after `date` (searches up to 400 days), nil if none.
    static func nextOccurrence(of reminder: Reminder,
                               after date: Date,
                               calendar: Calendar = .current) -> Date? {
        let totalDays = 400
        let chunk = 14
        var searched = 0
        var from = date
        while searched < totalDays {
            let span = min(chunk, totalDays - searched)
            guard let to = calendar.date(byAdding: .day, value: span, to: from) else { return nil }
            if let first = occurrences(of: reminder, after: from, through: to, calendar: calendar).first {
                return first
            }
            from = to
            searched += span
        }
        return nil
    }

    // MARK: - Private

    /// Fire dates on one calendar day (not filtered by the query range).
    private static func fireDates(of reminder: Reminder, on day: Date, calendar: Calendar) -> [Date] {
        let weekdayNumber = calendar.component(.weekday, from: day)
        let weekday = Weekday(rawValue: weekdayNumber)

        switch reminder.recurrence {
        case .once(let onceDay):
            guard calendar.isDate(day, inSameDayAs: onceDay) else { return [] }
            return [reminder.time.date(on: day, calendar: calendar)]

        case .daily:
            return [reminder.time.date(on: day, calendar: calendar)]

        case .weekly(let days):
            guard let weekday = weekday, days.contains(weekday) else { return [] }
            return [reminder.time.date(on: day, calendar: calendar)]

        case .interval(let minutes, let until, let days):
            guard let weekday = weekday, days.contains(weekday) else { return [] }
            let step = max(minutes, 5)
            let first = reminder.time.minutesSinceMidnight
            let last = until.minutesSinceMidnight
            guard last >= first else {
                return [reminder.time.date(on: day, calendar: calendar)]
            }
            var dates: [Date] = []
            var m = first
            while m <= last {
                dates.append(TimeOfDay(minutesSinceMidnight: m).date(on: day, calendar: calendar))
                m += step
            }
            return dates
        }
    }
}
