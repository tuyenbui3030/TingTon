import XCTest
@testable import TingTon

@MainActor
final class AppModelTests: XCTestCase {
    private var center: MockNotificationCenterClient!
    private var model: AppModel!

    override func setUp() async throws {
        let mock = MockNotificationCenterClient()
        center = mock
        model = AppModel(reminderStore: ReminderStore(fileURL: nil),
                         settingsStore: SettingsStore(fileURL: nil),
                         soundStore: CustomSoundStore(fileURL: nil, soundsDirectory: makeTempSoundsDirectory()),
                         center: mock,
                         calendar: nil,
                         isUITesting: false)
    }

    private func reminder(_ title: String = "Nước", hour: Int = 9) -> Reminder {
        Reminder(title: title, emoji: "💧", category: .water, time: TimeOfDay(hour: hour, minute: 0), recurrence: .daily)
    }

    private func hasRequests(for r: Reminder) -> Bool {
        center.identifiers.contains { $0.hasPrefix(r.id.uuidString) }
    }

    func testAddReminderPersistsAndReschedules() async {
        let r = reminder()
        model.addReminder(r)
        XCTAssertEqual(model.reminderStore.reminders, [r])
        let scheduled = await eventually { self.hasRequests(for: r) }
        XCTAssertTrue(scheduled)
    }

    func testAddRemindersBatch() async {
        let a = reminder("A"), b = reminder("B", hour: 10)
        model.addReminders([a, b])
        XCTAssertEqual(model.reminderStore.reminders.count, 2)
        let scheduled = await eventually { self.hasRequests(for: a) && self.hasRequests(for: b) }
        XCTAssertTrue(scheduled)
    }

    func testUpdateReminderPersists() async {
        var r = reminder()
        model.addReminder(r)
        r.title = "Nước 2"
        model.updateReminder(r)
        XCTAssertEqual(model.reminderStore.reminder(id: r.id)?.title, "Nước 2")
        let updated = await eventually {
            self.center.requests.contains { $0.content.title == "💧 Nước 2" }
        }
        XCTAssertTrue(updated)
    }

    func testDeleteReminderRemovesRequests() async {
        let r = reminder()
        model.addReminder(r)
        let added = await eventually { self.hasRequests(for: r) }
        XCTAssertTrue(added)

        model.deleteReminder(id: r.id)
        XCTAssertNil(model.reminderStore.reminder(id: r.id))
        let removed = await eventually { !self.hasRequests(for: r) }
        XCTAssertTrue(removed)
    }

    func testSetEnabledTogglesScheduling() async {
        let r = reminder()
        model.addReminder(r)
        let added = await eventually { self.hasRequests(for: r) }
        XCTAssertTrue(added)

        model.setEnabled(false, for: r.id)
        XCTAssertEqual(model.reminderStore.reminder(id: r.id)?.enabled, false)
        let removed = await eventually { !self.hasRequests(for: r) }
        XCTAssertTrue(removed)

        model.setEnabled(true, for: r.id)
        let again = await eventually { self.hasRequests(for: r) }
        XCTAssertTrue(again)
    }

    func testSilenceSetsAndClearsSilencedUntil() {
        XCTAssertFalse(model.isSilenced)
        XCTAssertNil(model.silencedUntil)
        let before = Date()
        model.silence(for: 3600)
        XCTAssertTrue(model.isSilenced)
        let until = try? XCTUnwrap(model.settingsStore.settings.silencedUntil)
        XCTAssertNotNil(until)
        XCTAssertEqual(until?.timeIntervalSince(before) ?? 0, 3600, accuracy: 5)
        XCTAssertNotNil(model.silencedUntil)

        model.cancelSilence()
        XCTAssertFalse(model.isSilenced)
        XCTAssertNil(model.settingsStore.settings.silencedUntil)
    }

    func testSilenceActionRoutesThroughHandle() {
        model.handle(action: NotificationIDs.actionSilence1h, reminderID: nil)
        XCTAssertTrue(model.isSilenced)
    }

    func testUpdateSettingsMutatesAndReschedules() async {
        let r = reminder()
        model.addReminder(r)
        _ = await eventually { self.hasRequests(for: r) }
        model.updateSettings { $0.quietPolicy = .skip }
        XCTAssertEqual(model.settingsStore.settings.quietPolicy, .skip)
    }

    func testDeleteSoundFallsBackToVoicePack() async {
        let sound = CustomSound(name: "Mine", fileName: "\(UUID().uuidString).caf", duration: 2)
        model.soundStore.add(sound)
        var r = reminder()
        r.sound = .custom(id: sound.id)
        model.addReminder(r)
        XCTAssertEqual(model.soundName(for: r.sound), "Mine")

        model.deleteSound(id: sound.id)
        XCTAssertNil(model.soundStore.sound(id: sound.id))
        XCTAssertEqual(model.reminderStore.reminder(id: r.id)?.sound, .voicePack)
    }

    func testSoundNames() {
        XCTAssertEqual(model.soundName(for: .voicePack), "😏 Bạn thân (ngẫu nhiên)")
        XCTAssertEqual(model.soundName(for: .systemDefault), "🔔 Âm mặc định iOS")
    }

    func testTodayItemsMarksPastAndSorts() {
        let cal = Calendar.current
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
        model.addReminder(reminder("Sau", hour: 18))
        model.addReminder(reminder("Trước", hour: 9))
        model.addReminder(Reminder(title: "Tắt", emoji: "💧", time: TimeOfDay(hour: 10, minute: 0), recurrence: .daily, enabled: false))

        let items = model.todayItems(now: noon)
        XCTAssertEqual(items.map { $0.reminder.title }, ["Trước", "Sau"])
        XCTAssertEqual(items.map { $0.isPast }, [true, false])
        XCTAssertTrue(items.allSatisfy { $0.mode == .voice && $0.reason == nil })
    }

    func testTodayItemsShowsQuietHoursReasonEvenWhenSkipped() {
        let cal = Calendar.current
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
        model.updateSettings {
            $0.quietWindows = [QuietWindow(start: TimeOfDay(hour: 8, minute: 0), end: TimeOfDay(hour: 10, minute: 0))]
            $0.quietPolicy = .skip
        }
        model.addReminder(reminder("Sớm", hour: 9))
        let items = model.todayItems(now: noon)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.mode, .quiet)
        XCTAssertEqual(items.first?.reason, .quietHours)
    }

    func testCompleteOnboardingAddsStartersAndFlag() async {
        let starter = reminder("Starter")
        await model.completeOnboarding(with: [starter])
        XCTAssertTrue(model.settingsStore.settings.hasOnboarded)
        XCTAssertEqual(model.reminderStore.reminders.count, 1)
        XCTAssertTrue(hasRequests(for: starter))
        XCTAssertEqual(model.authorization, .authorized)
    }

    func testRecordLineDeduplicates() {
        model.recordLine(lineID: "w1", categoryRaw: "water")
        model.recordLine(lineID: "w1", categoryRaw: "water")
        model.recordLine(lineID: "w2", categoryRaw: "water")
        XCTAssertEqual(model.settingsStore.settings.recentLineIDs["water"], ["w1", "w2"])
    }
}
