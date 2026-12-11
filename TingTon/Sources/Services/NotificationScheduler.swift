import Foundation
import UserNotifications

protocol NotificationScheduling: AnyObject {
    func schedule(reminder: Reminder) async throws
    func cancel(reminderID: UUID)
    func reschedule(reminder: Reminder) async throws
    /// Global replan (64-request budget) — the others delegate to it.
    func rescheduleAll() async
}

enum NotificationIDs {
    static let categoryReminder = "TINGTON_REMINDER"
    static let actionSilence1h = "SILENCE_1H"
    static let actionSnooze10 = "SNOOZE_10"
    static let userInfoReminderID = "reminderID"
    static let userInfoLineID = "lineID"
    static let userInfoCategory = "category"
}

final class NotificationScheduler: NotificationScheduling {
    private let center: NotificationCenterClient
    private let reminderStore: ReminderStore
    private let settingsStore: SettingsStore
    private let soundStore: CustomSoundStore
    private let calendarProvider: CalendarProviding?
    private let now: () -> Date
    private let planner: NotificationPlanner
    private let voicePackProvider: (Personality) -> VoicePack

    private let lock = NSLock()
    private var tail: Task<Void, Never>?

    init(center: NotificationCenterClient,
         reminderStore: ReminderStore,
         settingsStore: SettingsStore,
         soundStore: CustomSoundStore,
         calendar: CalendarProviding?,
         now: @escaping () -> Date = Date.init,
         planner: NotificationPlanner = NotificationPlanner(),
         voicePackProvider: @escaping (Personality) -> VoicePack = { VoicePack.load($0) }) {
        self.center = center
        self.reminderStore = reminderStore
        self.settingsStore = settingsStore
        self.soundStore = soundStore
        self.calendarProvider = calendar
        self.now = now
        self.planner = planner
        self.voicePackProvider = voicePackProvider
    }

    // MARK: - NotificationScheduling

    func schedule(reminder: Reminder) async throws {
        await rescheduleAll()
    }

    func reschedule(reminder: Reminder) async throws {
        await rescheduleAll()
    }

    func cancel(reminderID: UUID) {
        let center = self.center
        let prefix = reminderID.uuidString
        let snoozePrefix = "snooze|\(prefix)|"
        Task {
            let ids = await center.pendingRequestIdentifiers()
                .filter { $0.hasPrefix(prefix) || $0.hasPrefix(snoozePrefix) }
            if !ids.isEmpty {
                center.removePendingRequests(withIdentifiers: ids)
            }
        }
    }

    /// Runs replans strictly one after another; every caller returns after its own replan finished.
    func rescheduleAll() async {
        await enqueueReplan().value
    }

    private func enqueueReplan() -> Task<Void, Never> {
        lock.lock()
        defer { lock.unlock() }
        let previous = tail
        let task = Task { [weak self] in
            await previous?.value
            await self?.performReschedule()
        }
        tail = task
        return task
    }

    // MARK: - Extras

    /// One-shot "again in N minutes" notification for a reminder.
    func scheduleSnooze(reminderID: UUID, minutes: Int = 10) async {
        let snap = await takeSnapshot()
        guard let reminder = snap.reminders.first(where: { $0.id == reminderID }) else { return }
        let pack = voicePackProvider(snap.settings.personality)
        var picker = VoiceLinePicker(recent: snap.settings.recentLineIDs)
        let line = picker.pick(from: pack.lines(for: reminder.category), category: reminder.category)

        let current = now()
        let fire = current.addingTimeInterval(Double(max(minutes, 1)) * 60)
        let effective = NotificationPlanner.effectiveMode(base: reminder.notificationMode,
                                                          at: fire,
                                                          settings: snap.settings,
                                                          busy: [],
                                                          calendar: planner.calendar)
        let mode = effective?.mode ?? .quiet
        let sound = Self.resolveSound(mode: mode, sound: reminder.sound, line: line, customSounds: snap.sounds)

        let content = Self.makeContent(title: reminder.displayTitle,
                                       body: line?.text ?? "Tíng ton! \(reminder.title)",
                                       reminderID: reminder.id,
                                       lineID: line?.id,
                                       category: reminder.category,
                                       mode: mode,
                                       soundFile: sound.file,
                                       useDefaultSound: sound.useDefault)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: fire.timeIntervalSince(current), repeats: false)
        let id = "snooze|\(reminder.id.uuidString)|\(Int(fire.timeIntervalSince1970))"
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        } catch {
            NSLog("TingTon: snooze failed: %@", String(describing: error))
        }
    }

    /// "Gửi thử 1 tíng ton": a water line with its audio, 3 seconds from now.
    func scheduleTest() async {
        let snap = await takeSnapshot()
        let pack = voicePackProvider(snap.settings.personality)
        let lines = pack.lines(for: .water)
        let line = lines.filter { $0.audioFile != nil }.randomElement() ?? lines.randomElement()

        let current = now()
        let content = Self.makeContent(title: "🛎️ Tíng ton!",
                                       body: line?.text ?? "Tíng ton! Thử thôi mà.",
                                       reminderID: nil,
                                       lineID: line?.id,
                                       category: .water,
                                       mode: .voice,
                                       soundFile: line?.audioFile,
                                       useDefaultSound: line?.audioFile == nil)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let id = "test|\(Int(current.timeIntervalSince1970))"
        do {
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        } catch {
            NSLog("TingTon: test notification failed: %@", String(describing: error))
        }
    }

    // MARK: - Planning

    private struct Snapshot {
        let reminders: [Reminder]
        let settings: AppSettings
        let sounds: [CustomSound]
    }

    private func takeSnapshot() async -> Snapshot {
        await MainActor.run {
            Snapshot(reminders: self.reminderStore.reminders,
                     settings: self.settingsStore.settings,
                     sounds: self.soundStore.sounds)
        }
    }

    private func performReschedule() async {
        let snap = await takeSnapshot()
        let current = now()
        let horizonEnd = planner.calendar.date(byAdding: .day, value: planner.horizonDays, to: current)
            ?? current.addingTimeInterval(Double(planner.horizonDays) * 86_400)

        var busy: [DateInterval] = []
        if snap.settings.calendarAware, let provider = calendarProvider {
            busy = provider.busyIntervals(from: current, to: horizonEnd)
        }

        let pack = voicePackProvider(snap.settings.personality)
        var picker = VoiceLinePicker(recent: snap.settings.recentLineIDs)
        var rng = SystemRandomNumberGenerator()
        let plan = planner.plan(reminders: snap.reminders,
                                settings: snap.settings,
                                voicePack: pack,
                                customSounds: snap.sounds,
                                busy: busy,
                                now: current,
                                picker: &picker,
                                rng: &rng)

        let pending = await center.pendingRequestIdentifiers()
        let managed = pending.filter { $0.contains("@") }
        if !managed.isEmpty {
            center.removePendingRequests(withIdentifiers: managed)
        }

        for item in plan {
            do {
                try await center.add(makeRequest(for: item))
            } catch {
                NSLog("TingTon: could not add %@: %@", item.id, String(describing: error))
            }
        }
    }

    private func makeRequest(for item: PlannedNotification) -> UNNotificationRequest {
        let content = Self.makeContent(title: item.title,
                                       body: item.body,
                                       reminderID: item.reminderID,
                                       lineID: item.lineID,
                                       category: item.category,
                                       mode: item.mode,
                                       soundFile: item.soundFileName,
                                       useDefaultSound: item.usesSystemDefaultSound)
        let comps = planner.calendar.dateComponents([.year, .month, .day, .hour, .minute, .second],
                                                    from: item.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        return UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)
    }

    // MARK: - Helpers

    static func makeContent(title: String,
                            body: String,
                            reminderID: UUID?,
                            lineID: String?,
                            category: VoiceCategory,
                            mode: NotificationMode,
                            soundFile: String?,
                            useDefaultSound: Bool) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = NotificationIDs.categoryReminder
        var info: [AnyHashable: Any] = [NotificationIDs.userInfoCategory: category.rawValue]
        if let reminderID = reminderID {
            info[NotificationIDs.userInfoReminderID] = reminderID.uuidString
            content.threadIdentifier = reminderID.uuidString
        }
        if let lineID = lineID {
            info[NotificationIDs.userInfoLineID] = lineID
        }
        content.userInfo = info
        content.interruptionLevel = (mode == .quiet) ? .passive : .active
        if mode == .voice {
            if let file = soundFile {
                content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: file))
            } else if useDefaultSound {
                content.sound = UNNotificationSound.default
            }
        }
        return content
    }

    /// Same rules as `NotificationPlanner` (used for snoozes).
    static func resolveSound(mode: NotificationMode,
                             sound: ReminderSound,
                             line: VoiceLine?,
                             customSounds: [CustomSound]) -> (file: String?, useDefault: Bool) {
        guard mode == .voice else { return (nil, false) }
        switch sound {
        case .systemDefault:
            return (nil, true)
        case .custom(let id):
            if let custom = customSounds.first(where: { $0.id == id }) {
                return (custom.fileName, false)
            }
            if let file = line?.audioFile { return (file, false) }
            return (nil, true)
        case .voicePack:
            if let file = line?.audioFile { return (file, false) }
            return (nil, true)
        }
    }
}
