import Foundation
import Combine
import UserNotifications
import AudioToolbox

enum NotificationAuthorization: Equatable {
    case notDetermined, denied, authorized
}

struct TodayItem: Identifiable, Equatable {
    let id: String                   // "\(reminder.id)@\(Int(date.timeIntervalSince1970))"
    let reminder: Reminder
    let date: Date
    let mode: NotificationMode       // effective (overrides applied; skipped-by-quiet-hours shows .quiet with reason .quietHours)
    let reason: OverrideReason?
    let isPast: Bool
}

/// Façade used by every view: mutates the stores, then replans notifications.
@MainActor
final class AppModel: ObservableObject {
    static let shared: AppModel = AppModel.makeShared()

    let reminderStore: ReminderStore
    let settingsStore: SettingsStore
    let soundStore: CustomSoundStore
    let audioPlayer: AudioPreviewPlayer
    let scheduler: NotificationScheduling
    let isUITesting: Bool

    @Published private(set) var authorization: NotificationAuthorization = .notDetermined
    @Published private(set) var pendingCount: Int = 0

    private let concreteScheduler: NotificationScheduler
    private let center: NotificationCenterClient
    private let calendarProvider: CalendarProviding?
    private var cachedPack: VoicePack?

    init(reminderStore: ReminderStore,
         settingsStore: SettingsStore,
         soundStore: CustomSoundStore,
         center: NotificationCenterClient,
         calendar: CalendarProviding?,
         isUITesting: Bool) {
        self.reminderStore = reminderStore
        self.settingsStore = settingsStore
        self.soundStore = soundStore
        self.center = center
        self.calendarProvider = calendar
        self.isUITesting = isUITesting
        self.audioPlayer = AudioPreviewPlayer()
        let concrete = NotificationScheduler(center: center,
                                             reminderStore: reminderStore,
                                             settingsStore: settingsStore,
                                             soundStore: soundStore,
                                             calendar: calendar)
        self.concreteScheduler = concrete
        self.scheduler = concrete

        if isUITesting {
            settingsStore.settings.hasOnboarded = true
            authorization = .authorized
        }
    }

    private static func makeShared() -> AppModel {
        let uiTesting = ProcessInfo.processInfo.arguments.contains("-UITesting")
        if uiTesting {
            let dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("TingTonUITesting-Sounds", isDirectory: true)
            return AppModel(reminderStore: ReminderStore(fileURL: nil),
                            settingsStore: SettingsStore(fileURL: nil),
                            soundStore: CustomSoundStore(fileURL: nil, soundsDirectory: dir),
                            center: NoopNotificationCenterClient(),
                            calendar: nil,
                            isUITesting: true)
        }
        return AppModel(
            reminderStore: ReminderStore(fileURL: JSONFileStore<[Reminder]>.applicationSupportURL(fileName: "reminders.json")),
            settingsStore: SettingsStore(fileURL: JSONFileStore<AppSettings>.applicationSupportURL(fileName: "settings.json")),
            soundStore: CustomSoundStore(fileURL: JSONFileStore<[CustomSound]>.applicationSupportURL(fileName: "sounds.json"),
                                         soundsDirectory: CustomSoundStore.librarySoundsDirectory()),
            center: SystemNotificationCenterClient(),
            calendar: CalendarService(),
            isUITesting: false)
    }

    // MARK: - Reminders

    func addReminder(_ reminder: Reminder) {
        reminderStore.add(reminder)
        requestReschedule()
    }

    func addReminders(_ reminders: [Reminder]) {
        reminderStore.add(contentsOf: reminders)
        requestReschedule()
    }

    func updateReminder(_ reminder: Reminder) {
        reminderStore.update(reminder)
        requestReschedule()
    }

    func deleteReminder(id: UUID) {
        reminderStore.delete(id: id)
        requestReschedule()
    }

    func setEnabled(_ enabled: Bool, for id: UUID) {
        reminderStore.setEnabled(enabled, id: id)
        requestReschedule()
    }

    // MARK: - Silence / settings

    var isSilenced: Bool {
        settingsStore.settings.isSilenced(at: Date())
    }

    /// The end of the current silence, or nil when not silenced.
    var silencedUntil: Date? {
        isSilenced ? settingsStore.settings.silencedUntil : nil
    }

    func silence(for duration: TimeInterval) {
        settingsStore.settings.silencedUntil = Date().addingTimeInterval(duration)
        requestReschedule()
    }

    func cancelSilence() {
        settingsStore.settings.silencedUntil = nil
        requestReschedule()
    }

    func updateSettings(_ mutate: (inout AppSettings) -> Void) {
        var copy = settingsStore.settings
        mutate(&copy)
        settingsStore.settings = copy
        requestReschedule()
    }

    func setCalendarAware(_ on: Bool) async -> Bool {
        guard on else {
            updateSettings { $0.calendarAware = false }
            return false
        }
        var granted = calendarProvider?.isAuthorized ?? false
        if !granted, let service = calendarProvider as? CalendarService {
            granted = await service.requestAccess()
        }
        updateSettings { $0.calendarAware = granted }
        return granted
    }

    var calendarAuthorized: Bool {
        calendarProvider?.isAuthorized ?? false
    }

    // MARK: - Permissions / lifecycle

    private var usesSystemCenter: Bool {
        center is SystemNotificationCenterClient
    }

    func requestNotificationPermission() async -> Bool {
        guard usesSystemCenter else {
            authorization = .authorized
            return true
        }
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])) ?? false
        await refreshAuthorization()
        return granted
    }

    func refreshAuthorization() async {
        guard usesSystemCenter else { return }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            authorization = .authorized
        case .denied:
            authorization = .denied
        case .notDetermined:
            authorization = .notDetermined
        @unknown default:
            authorization = .notDetermined
        }
    }

    func refreshOnForeground() async {
        await refreshAuthorization()

        if let until = settingsStore.settings.silencedUntil, until <= Date() {
            settingsStore.settings.silencedUntil = nil
        }

        if usesSystemCenter {
            let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
            let ordered = delivered.sorted { $0.date < $1.date }
            for notification in ordered {
                let info = notification.request.content.userInfo
                if let lineID = info[NotificationIDs.userInfoLineID] as? String,
                   let category = info[NotificationIDs.userInfoCategory] as? String {
                    recordLine(lineID: lineID, categoryRaw: category)
                }
            }
        }

        await scheduler.rescheduleAll()
        await refreshPendingCount()
    }

    func completeOnboarding(with starters: [Reminder]) async {
        reminderStore.add(contentsOf: starters)
        settingsStore.settings.hasOnboarded = true
        _ = await requestNotificationPermission()
        await scheduler.rescheduleAll()
        await refreshPendingCount()
    }

    func sendTestNotification() {
        Task {
            await concreteScheduler.scheduleTest()
            await refreshPendingCount()
        }
    }

    /// Records a delivered/tapped line in the history (de-duplicated). Used by the notification delegate.
    func recordLine(lineID: String, categoryRaw: String) {
        var settings = settingsStore.settings
        var picker = VoiceLinePicker(recent: settings.recentLineIDs)
        if picker.recent[categoryRaw]?.contains(lineID) == true { return }
        guard let category = VoiceCategory(rawValue: categoryRaw) else { return }
        picker.record(lineID: lineID, category: category)
        settings.recentLineIDs = picker.recent
        settingsStore.settings = settings
    }

    // MARK: - Read helpers

    var voicePack: VoicePack {
        let personality = settingsStore.settings.personality
        if let pack = cachedPack, pack.personality == personality {
            return pack
        }
        let pack = VoicePack.load(personality)
        cachedPack = pack
        return pack
    }

    func todayItems(now: Date = Date()) -> [TodayItem] {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: now)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return [] }
        let settings = settingsStore.settings
        var busy: [DateInterval] = []
        if settings.calendarAware, let provider = calendarProvider {
            busy = provider.busyIntervals(from: dayStart, to: dayEnd)
        }

        var items: [TodayItem] = []
        for reminder in reminderStore.reminders where reminder.enabled {
            let dates = RecurrenceEngine.occurrences(of: reminder,
                                                     after: dayStart.addingTimeInterval(-1),
                                                     through: dayEnd.addingTimeInterval(-1),
                                                     calendar: calendar)
            for date in dates {
                let effective = NotificationPlanner.effectiveMode(base: reminder.notificationMode,
                                                                  at: date,
                                                                  settings: settings,
                                                                  busy: busy,
                                                                  calendar: calendar)
                let mode = effective?.mode ?? .quiet
                let reason: OverrideReason? = effective == nil ? .quietHours : effective?.reason
                items.append(TodayItem(id: "\(reminder.id)@\(Int(date.timeIntervalSince1970))",
                                       reminder: reminder,
                                       date: date,
                                       mode: mode,
                                       reason: reason,
                                       isPast: date <= now))
            }
        }
        items.sort { a, b in
            if a.date != b.date { return a.date < b.date }
            return a.reminder.title < b.reminder.title
        }
        return items
    }

    func previewVoice(for category: VoiceCategory) {
        let lines = voicePack.lines(for: category)
        let playable = lines.filter { $0.audioFile != nil }
        guard let line = (playable.isEmpty ? lines : playable).randomElement(),
              let file = line.audioFile else { return }
        audioPlayer.play(fileName: file, id: line.id)
    }

    func preview(sound: ReminderSound, category: VoiceCategory) {
        switch sound {
        case .voicePack:
            previewVoice(for: category)
        case .custom(let id):
            if let custom = soundStore.sound(id: id) {
                audioPlayer.play(url: soundStore.fileURL(for: custom), id: id.uuidString)
            } else {
                previewVoice(for: category)
            }
        case .systemDefault:
            AudioServicesPlaySystemSound(1007)
        }
    }

    func soundName(for sound: ReminderSound) -> String {
        let personality = settingsStore.settings.personality
        let voiceName = "\(personality.emoji) \(personality.name) (ngẫu nhiên)"
        switch sound {
        case .voicePack:
            return voiceName
        case .custom(let id):
            return soundStore.sound(id: id)?.name ?? voiceName
        case .systemDefault:
            return "🔔 Âm mặc định iOS"
        }
    }

    // MARK: - Custom sounds

    func importSound(from url: URL, name: String) async throws -> CustomSound {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        return try await makeCustomSound(from: url, name: name)
    }

    func saveRecording(at url: URL, name: String) async throws -> CustomSound {
        try await makeCustomSound(from: url, name: name)
    }

    func deleteSound(id: UUID) {
        for reminder in reminderStore.reminders {
            if case .custom(let soundID) = reminder.sound, soundID == id {
                var fixed = reminder
                fixed.sound = .voicePack
                reminderStore.update(fixed)
            }
        }
        audioPlayer.stop()
        soundStore.delete(id: id)
        requestReschedule()
    }

    private func makeCustomSound(from url: URL, name: String) async throws -> CustomSound {
        let directory = soundStore.soundsDirectory
        let result = try await Task.detached {
            try AudioProcessor.makeNotificationSound(from: url, directory: directory)
        }.value
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let sound = CustomSound(name: trimmed.isEmpty ? "Giọng của tôi" : trimmed,
                                fileName: result.fileName,
                                duration: result.duration)
        soundStore.add(sound)
        return sound
    }

    // MARK: - Notification actions

    func handle(action identifier: String, reminderID: UUID?) {
        switch identifier {
        case NotificationIDs.actionSilence1h:
            silence(for: 3600)
        case NotificationIDs.actionSnooze10:
            if let reminderID = reminderID {
                Task {
                    await concreteScheduler.scheduleSnooze(reminderID: reminderID, minutes: 10)
                    await refreshPendingCount()
                }
            }
            requestReschedule()
        default:
            // Any other interaction (e.g. a tap) is a good moment to refill the window.
            requestReschedule()
        }
    }

    // MARK: - Private

    private func requestReschedule() {
        Task {
            await scheduler.rescheduleAll()
            await refreshPendingCount()
        }
    }

    private func refreshPendingCount() async {
        pendingCount = await center.pendingRequestIdentifiers().count
    }
}
