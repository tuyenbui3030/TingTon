import Foundation

enum OverrideReason: String, Codable, Equatable {
    case silenced, meeting, quietHours

    var label: String {
        switch self {
        case .silenced: return "Đang tạm im"
        case .meeting: return "Đang họp"
        case .quietHours: return "Giờ yên tĩnh"
        }
    }
}

struct PlannedNotification: Equatable, Identifiable {
    let id: String                 // "\(reminderID.uuidString)@\(Int(fireDate.timeIntervalSince1970))"
    let reminderID: UUID
    let fireDate: Date
    let title: String              // reminder.displayTitle
    let body: String               // picked line text (or "Tíng ton! \(title)" if no line)
    let lineID: String?
    let category: VoiceCategory
    let mode: NotificationMode     // effective mode after overrides
    let reason: OverrideReason?
    let soundFileName: String?     // non-nil only when mode == .voice and a file sound applies
    let usesSystemDefaultSound: Bool
}

struct NotificationPlanner {
    var maxPending: Int = 60
    var horizonDays: Int = 14
    var calendar: Calendar = .current

    init(maxPending: Int = 60, horizonDays: Int = 14, calendar: Calendar = .current) {
        self.maxPending = maxPending
        self.horizonDays = horizonDays
        self.calendar = calendar
    }

    /// Override order: silenced → .silent(cap), busy (meeting) → .silent(cap),
    /// quiet hours → .quiet(cap) or nil when policy == .skip.
    /// `reason` = first applicable override that actually lowered the mode.
    static func effectiveMode(base: NotificationMode,
                              at date: Date,
                              settings: AppSettings,
                              busy: [DateInterval],
                              calendar: Calendar) -> (mode: NotificationMode, reason: OverrideReason?)? {
        var mode = base
        var reason: OverrideReason? = nil

        if settings.isSilenced(at: date) {
            let capped = mode.capped(at: .silent)
            if capped != mode {
                mode = capped
                reason = reason ?? .silenced
            }
        }

        if busy.contains(where: { $0.start <= date && date < $0.end }) {
            let capped = mode.capped(at: .silent)
            if capped != mode {
                mode = capped
                reason = reason ?? .meeting
            }
        }

        if settings.isInQuietHours(date, calendar: calendar) {
            if settings.quietPolicy == .skip {
                return nil
            }
            let capped = mode.capped(at: .quiet)
            if capped != mode {
                mode = capped
                reason = reason ?? .quietHours
            }
        }

        return (mode, reason)
    }

    /// Enabled reminders only; occurrences in (now, now + horizonDays]; sorted by date
    /// (tie → title → id); skipped ones dropped; first `maxPending` kept; one line picked per
    /// kept occurrence in date order via `picker`.
    func plan<R: RandomNumberGenerator>(reminders: [Reminder],
                                        settings: AppSettings,
                                        voicePack: VoicePack,
                                        customSounds: [CustomSound],
                                        busy: [DateInterval],
                                        now: Date,
                                        picker: inout VoiceLinePicker,
                                        rng: inout R) -> [PlannedNotification] {
        guard maxPending > 0 else { return [] }
        let end = calendar.date(byAdding: .day, value: horizonDays, to: now)
            ?? now.addingTimeInterval(Double(horizonDays) * 86_400)

        var occurrences: [(reminder: Reminder, date: Date)] = []
        for reminder in reminders where reminder.enabled {
            for date in RecurrenceEngine.occurrences(of: reminder, after: now, through: end, calendar: calendar) {
                occurrences.append((reminder, date))
            }
        }
        occurrences.sort { a, b in
            if a.date != b.date { return a.date < b.date }
            if a.reminder.title != b.reminder.title { return a.reminder.title < b.reminder.title }
            return a.reminder.id.uuidString < b.reminder.id.uuidString
        }

        var planned: [PlannedNotification] = []
        for item in occurrences {
            if planned.count >= maxPending { break }
            let reminder = item.reminder
            guard let effective = NotificationPlanner.effectiveMode(base: reminder.notificationMode,
                                                                    at: item.date,
                                                                    settings: settings,
                                                                    busy: busy,
                                                                    calendar: calendar) else {
                continue
            }

            let lines = voicePack.lines(for: reminder.category)
            let line = picker.pick(from: lines, category: reminder.category, using: &rng)

            var soundFile: String? = nil
            var usesDefault = false
            if effective.mode == .voice {
                switch reminder.sound {
                case .systemDefault:
                    usesDefault = true
                case .custom(let id):
                    if let custom = customSounds.first(where: { $0.id == id }) {
                        soundFile = custom.fileName
                    } else if let file = line?.audioFile {
                        soundFile = file
                    } else {
                        usesDefault = true
                    }
                case .voicePack:
                    if let file = line?.audioFile {
                        soundFile = file
                    } else {
                        usesDefault = true
                    }
                }
            }

            planned.append(PlannedNotification(
                id: "\(reminder.id.uuidString)@\(Int(item.date.timeIntervalSince1970))",
                reminderID: reminder.id,
                fireDate: item.date,
                title: reminder.displayTitle,
                body: line?.text ?? "Tíng ton! \(reminder.title)",
                lineID: line?.id,
                category: reminder.category,
                mode: effective.mode,
                reason: effective.reason,
                soundFileName: soundFile,
                usesSystemDefaultSound: usesDefault
            ))
        }
        return planned
    }
}
