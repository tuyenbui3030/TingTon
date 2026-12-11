import Foundation

/// A wall-clock time without a date (hour 0-23, minute 0-59).
struct TimeOfDay: Codable, Hashable, Comparable {
    var hour: Int
    var minute: Int

    init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    /// Wraps modulo 1440 (24 h).
    init(minutesSinceMidnight: Int) {
        let m = ((minutesSinceMidnight % 1440) + 1440) % 1440
        self.hour = m / 60
        self.minute = m % 60
    }

    init(date: Date, calendar: Calendar = .current) {
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: comps.hour ?? 0, minute: comps.minute ?? 0)
    }

    var minutesSinceMidnight: Int { hour * 60 + minute }

    /// That calendar day at hh:mm:00.
    func date(on day: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: day)
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: start) ?? start
    }

    /// "09:05"
    var formatted: String {
        String(format: "%02d:%02d", hour, minute)
    }

    func adding(minutes: Int) -> TimeOfDay {
        TimeOfDay(minutesSinceMidnight: minutesSinceMidnight + minutes)
    }

    static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
        lhs.minutesSinceMidnight < rhs.minutesSinceMidnight
    }
}
