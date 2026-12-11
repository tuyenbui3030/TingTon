import Foundation

enum OfficeRoutineGenerator {
    /// startWork at workStart, lunch at lunchStart, endWork at workEnd; each selected activity once in the
    /// morning block [workStart, lunchStart) and once in the afternoon block [lunchEnd, workEnd), evenly spaced,
    /// rounded to 5 min, strictly inside the block, never two reminders in the same minute. Sorted by time.
    static func generate(from profile: OfficeProfile) -> [Reminder] {
        let recurrence = Recurrence.weekly(days: profile.days)
        var reminders: [Reminder] = []
        var usedMinutes = Set<Int>()

        func addAnchor(_ category: VoiceCategory, _ time: TimeOfDay) {
            usedMinutes.insert(time.minutesSinceMidnight)
            reminders.append(Reminder.preset(category, time: time, recurrence: recurrence))
        }
        addAnchor(.startWork, profile.workStart)
        addAnchor(.lunch, profile.lunchStart)
        addAnchor(.endWork, profile.workEnd)

        let activities = VoiceCategory.officeActivities.filter { profile.activities.contains($0) }
        let blocks = [
            (start: profile.workStart.minutesSinceMidnight, end: profile.lunchStart.minutesSinceMidnight),
            (start: profile.lunchEnd.minutesSinceMidnight, end: profile.workEnd.minutesSinceMidnight)
        ]

        for block in blocks {
            let length = block.end - block.start
            guard length > 5, !activities.isEmpty else { continue }
            let k = activities.count
            for (i, activity) in activities.enumerated() {
                let raw = block.start + length * (i + 1) / (k + 1)
                var minute = ((raw + 2) / 5) * 5
                if minute <= block.start { minute = block.start + 5 }
                while usedMinutes.contains(minute) { minute += 5 }
                guard minute > block.start, minute < block.end else { continue }
                usedMinutes.insert(minute)
                reminders.append(Reminder.preset(activity,
                                                 time: TimeOfDay(minutesSinceMidnight: minute),
                                                 recurrence: recurrence))
            }
        }

        reminders.sort { a, b in
            if a.time != b.time { return a.time < b.time }
            return a.title < b.title
        }
        return reminders
    }
}
