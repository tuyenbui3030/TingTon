import XCTest
@testable import TingTon

final class StoreTests: XCTestCase {
    private func reminder(_ title: String, hour: Int = 9) -> Reminder {
        // whole-second createdAt so ISO-8601 round trips exactly
        Reminder(title: title, emoji: "💧", time: TimeOfDay(hour: hour, minute: 0),
                 createdAt: Date(timeIntervalSince1970: 1_800_000_000))
    }

    func testReminderStoreCRUD() {
        let store = ReminderStore(fileURL: nil)
        var a = reminder("A")
        let b = reminder("B", hour: 8)
        store.add(a)
        store.add(contentsOf: [b])
        XCTAssertEqual(store.reminders.map { $0.title }, ["A", "B"]) // insertion order
        XCTAssertEqual(store.sortedByTime.map { $0.title }, ["B", "A"])

        a.title = "A2"
        store.update(a)
        XCTAssertEqual(store.reminder(id: a.id)?.title, "A2")
        store.update(reminder("ghost")) // no-op
        XCTAssertEqual(store.reminders.count, 2)

        store.setEnabled(false, id: a.id)
        XCTAssertEqual(store.reminder(id: a.id)?.enabled, false)

        store.delete(id: a.id)
        XCTAssertNil(store.reminder(id: a.id))
        XCTAssertEqual(store.reminders.count, 1)

        store.replaceAll([])
        XCTAssertTrue(store.reminders.isEmpty)
    }

    func testReminderStorePersistReload() {
        let url = tempFileURL("reminders.json")
        let store = ReminderStore(fileURL: url)
        var r = reminder("Persist")
        r.recurrence = .weekly(days: Weekday.workdays)
        r.sound = .custom(id: UUID())
        store.add(r)
        store.add(reminder("Other"))
        store.setEnabled(false, id: r.id)

        let reloaded = ReminderStore(fileURL: url)
        XCTAssertEqual(reloaded.reminders.count, 2)
        var expected = r
        expected.enabled = false
        XCTAssertEqual(reloaded.reminders.first, expected)
    }

    func testReminderStoreCorruptFileGivesEmpty() throws {
        let url = tempFileURL("reminders.json")
        try Data("{not json".utf8).write(to: url)
        XCTAssertTrue(ReminderStore(fileURL: url).reminders.isEmpty)
        XCTAssertTrue(ReminderStore(fileURL: tempFileURL("missing.json")).reminders.isEmpty)
    }

    func testSettingsRoundTrip() {
        let url = tempFileURL("settings.json")
        let store = SettingsStore(fileURL: url)
        XCTAssertEqual(store.settings, AppSettings())
        store.settings.quietWindows = [QuietWindow(start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 7, minute: 30))]
        store.settings.quietPolicy = .skip
        store.settings.calendarAware = true
        store.settings.hasOnboarded = true
        store.settings.silencedUntil = Date(timeIntervalSince1970: 1_800_000_000)
        store.settings.recentLineIDs = ["water": ["w1", "w2"]]
        store.settings.officeProfile.days = [.monday]

        let reloaded = SettingsStore(fileURL: url)
        XCTAssertEqual(reloaded.settings, store.settings)
    }

    func testSettingsDecodesOldJSONMissingKeys() throws {
        let url = tempFileURL("settings.json")
        try Data(#"{"hasOnboarded": true, "futureKey": 1}"#.utf8).write(to: url)
        let store = SettingsStore(fileURL: url)
        XCTAssertTrue(store.settings.hasOnboarded)
        XCTAssertEqual(store.settings.quietPolicy, .deliverQuietly)
        XCTAssertEqual(store.settings.personality, .friend)
        XCTAssertFalse(store.settings.calendarAware)
        XCTAssertNil(store.settings.silencedUntil)
        XCTAssertTrue(store.settings.quietWindows.isEmpty)
        XCTAssertEqual(store.settings.officeProfile, .default)
        XCTAssertTrue(store.settings.recentLineIDs.isEmpty)
    }

    func testSettingsDecodeEmptyObject() throws {
        let s = try JSONDecoder().decode(AppSettings.self, from: Data("{}".utf8))
        XCTAssertEqual(s, AppSettings())
    }

    func testCustomSoundStoreDeleteRemovesFile() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("sounds-\(UUID().uuidString)", isDirectory: true)
        let meta = tempFileURL("sounds.json")
        let store = CustomSoundStore(fileURL: meta, soundsDirectory: dir)
        let sound = CustomSound(name: "Mine", fileName: "\(UUID().uuidString).caf", duration: 2,
                                createdAt: Date(timeIntervalSince1970: 1_800_000_000))
        try Data([0, 1, 2]).write(to: store.fileURL(for: sound))
        store.add(sound)
        XCTAssertEqual(store.sound(id: sound.id), sound)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.fileURL(for: sound).path))

        store.rename(id: sound.id, to: "Renamed")
        XCTAssertEqual(CustomSoundStore(fileURL: meta, soundsDirectory: dir).sounds.first?.name, "Renamed")

        store.delete(id: sound.id)
        XCTAssertNil(store.sound(id: sound.id))
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.fileURL(for: sound).path))
        XCTAssertTrue(CustomSoundStore(fileURL: meta, soundsDirectory: dir).sounds.isEmpty)
    }

    func testVoicePackFallbackAndLookup() {
        let pack = VoicePack.load(.friend, bundle: Bundle(for: StoreTests.self))
        for category in VoiceCategory.allCases {
            XCTAssertFalse(pack.lines(for: category).isEmpty, "\(category)")
        }
        let partial = VoicePack(personality: .friend, version: 1,
                                lines: ["generic": [VoiceLine(id: "g", text: "g", audioFile: nil)]])
        XCTAssertEqual(partial.lines(for: .water).map { $0.id }, ["g"])
    }

    func testTimeOfDayAndWeekdayBasics() {
        XCTAssertEqual(TimeOfDay(minutesSinceMidnight: 1500), TimeOfDay(hour: 1, minute: 0))
        XCTAssertEqual(TimeOfDay(minutesSinceMidnight: -60), TimeOfDay(hour: 23, minute: 0))
        XCTAssertEqual(TimeOfDay(hour: 9, minute: 5).formatted, "09:05")
        XCTAssertEqual(TimeOfDay(hour: 23, minute: 30).adding(minutes: 45), TimeOfDay(hour: 0, minute: 15))
        XCTAssertEqual(Weekday.allCases.sorted(), Weekday.mondayFirst)
        XCTAssertEqual(Weekday.sunday.shortName, "CN")
        XCTAssertEqual(VoiceCategory.presets.count, 8)
    }
}
