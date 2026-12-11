import XCTest
@testable import TingTon

final class NotificationPlannerTests: XCTestCase {
    private let cal = TestCal.calendar
    private let now = TestCal.monday(8)

    private var pack: VoicePack {
        VoicePack(personality: .friend, version: 1, lines: [
            "generic": [VoiceLine(id: "g1", text: "Tíng ton! generic", audioFile: "g1.wav")],
            "water": [VoiceLine(id: "w1", text: "Tíng ton! nước", audioFile: "w1.wav")]
        ])
    }

    private func run(_ reminders: [Reminder],
                     settings: AppSettings = AppSettings(),
                     pack: VoicePack? = nil,
                     custom: [CustomSound] = [],
                     busy: [DateInterval] = [],
                     maxPending: Int = 60,
                     horizon: Int = 14) -> [PlannedNotification] {
        let planner = NotificationPlanner(maxPending: maxPending, horizonDays: horizon, calendar: cal)
        var picker = VoiceLinePicker()
        var rng = SplitMix64(seed: 42)
        return planner.plan(reminders: reminders, settings: settings, voicePack: pack ?? self.pack,
                            customSounds: custom, busy: busy, now: now, picker: &picker, rng: &rng)
    }

    private func daily(_ title: String = "A", hour: Int = 9, category: VoiceCategory = .generic,
                       mode: NotificationMode = .voice, sound: ReminderSound = .voicePack,
                       enabled: Bool = true) -> Reminder {
        Reminder(title: title, emoji: "💧", category: category, time: TimeOfDay(hour: hour, minute: 0),
                 recurrence: .daily, notificationMode: mode, sound: sound, enabled: enabled)
    }

    func testDisabledRemindersExcluded() {
        let out = run([daily("On"), daily("Off", enabled: false)], horizon: 2)
        XCTAssertFalse(out.isEmpty)
        XCTAssertTrue(out.allSatisfy { $0.title.contains("On") })
    }

    func testMaxPendingCapKeepsEarliest() {
        let r = Reminder(title: "Spam", emoji: "💧", time: TimeOfDay(hour: 9, minute: 0),
                         recurrence: .interval(minutes: 5, until: TimeOfDay(hour: 23, minute: 55), days: Set(Weekday.allCases)))
        let out = run([r], maxPending: 10)
        XCTAssertEqual(out.count, 10)
        XCTAssertEqual(out.first?.fireDate, TestCal.monday(9))
        XCTAssertEqual(out.last?.fireDate, TestCal.monday(9, 45))
        XCTAssertEqual(out.map { $0.fireDate }, out.map { $0.fireDate }.sorted())
    }

    func testHorizonRespected() {
        let out = run([daily()], horizon: 3)
        let end = cal.date(byAdding: .day, value: 3, to: now)!
        XCTAssertEqual(out.count, 3)
        XCTAssertTrue(out.allSatisfy { $0.fireDate > now && $0.fireDate <= end })
    }

    func testVoiceUsesLineSound() {
        let out = run([daily(category: .water)], horizon: 1)
        XCTAssertEqual(out.count, 1)
        XCTAssertEqual(out[0].soundFileName, "w1.wav")
        XCTAssertFalse(out[0].usesSystemDefaultSound)
        XCTAssertEqual(out[0].body, "Tíng ton! nước")
        XCTAssertEqual(out[0].lineID, "w1")
        XCTAssertEqual(out[0].title, "💧 A")
        XCTAssertEqual(out[0].mode, .voice)
    }

    func testSilentAndQuietHaveNoSound() {
        for mode in [NotificationMode.silent, .quiet] {
            let out = run([daily(mode: mode)], horizon: 1)
            XCTAssertEqual(out.first?.mode, mode)
            XCTAssertNil(out.first?.soundFileName)
            XCTAssertEqual(out.first?.usesSystemDefaultSound, false)
        }
    }

    func testCustomSoundPresentAndMissing() {
        let sound = CustomSound(name: "Mine", fileName: "mine.caf", duration: 3)
        let present = run([daily(sound: .custom(id: sound.id))], custom: [sound], horizon: 1)
        XCTAssertEqual(present.first?.soundFileName, "mine.caf")
        XCTAssertEqual(present.first?.usesSystemDefaultSound, false)

        let missing = run([daily(sound: .custom(id: UUID()))], custom: [sound], horizon: 1)
        XCTAssertEqual(missing.first?.soundFileName, "g1.wav") // falls back like .voicePack
    }

    func testSystemDefaultSound() {
        let out = run([daily(sound: .systemDefault)], horizon: 1)
        XCTAssertNil(out.first?.soundFileName)
        XCTAssertEqual(out.first?.usesSystemDefaultSound, true)
    }

    func testTextOnlyLineFallsBackToSystemSound() {
        let textOnly = VoicePack(personality: .friend, version: 1,
                                 lines: ["generic": [VoiceLine(id: "t", text: "chỉ chữ", audioFile: nil)]])
        let out = run([daily()], pack: textOnly, horizon: 1)
        XCTAssertNil(out.first?.soundFileName)
        XCTAssertEqual(out.first?.usesSystemDefaultSound, true)
        XCTAssertEqual(out.first?.body, "chỉ chữ")
    }

    func testIDsUniqueAndFormatted() {
        let r1 = daily("A"), r2 = daily("B")
        let out = run([r1, r2], horizon: 5)
        XCTAssertEqual(Set(out.map { $0.id }).count, out.count)
        for n in out {
            XCTAssertEqual(n.id, "\(n.reminderID.uuidString)@\(Int(n.fireDate.timeIntervalSince1970))")
        }
    }

    func testSameTimeTiesSortedByTitle() {
        let out = run([daily("Zed"), daily("Abe")], horizon: 1)
        XCTAssertEqual(out.map { $0.title }, ["💧 Abe", "💧 Zed"])
    }

    func testTogglingReminderChangesPlan() {
        var r = daily("Toggle")
        let on = run([r], horizon: 4)
        r.enabled = false
        let off = run([r], horizon: 4)
        XCTAssertEqual(on.count, 4)
        XCTAssertEqual(off.count, 0)
    }

    func testSkipPolicyDropsAndDoesNotCountAgainstCap() {
        var s = AppSettings()
        s.quietWindows = [QuietWindow(start: TimeOfDay(hour: 9, minute: 0), end: TimeOfDay(hour: 10, minute: 0))]
        s.quietPolicy = .skip
        let r = Reminder(title: "X", emoji: "💧", time: TimeOfDay(hour: 9, minute: 0),
                         recurrence: .interval(minutes: 30, until: TimeOfDay(hour: 11, minute: 0), days: Set(Weekday.allCases)))
        let out = run([r], settings: s, maxPending: 2, horizon: 1)
        XCTAssertEqual(out.map { $0.fireDate }, [TestCal.monday(10), TestCal.monday(10, 30)])
    }

    func testOverridesAreReportedOnPlan() {
        var s = AppSettings()
        s.silencedUntil = TestCal.monday(9, 30)
        let out = run([daily()], settings: s, horizon: 1)
        XCTAssertEqual(out.first?.mode, .silent)
        XCTAssertEqual(out.first?.reason, .silenced)
        XCTAssertNil(out.first?.soundFileName)
    }

    func testLinesDoNotRepeatConsecutivelyAcrossPlan() {
        let lines = (1...4).map { VoiceLine(id: "w\($0)", text: "t\($0)", audioFile: "w\($0).wav") }
        let p = VoicePack(personality: .friend, version: 1, lines: ["water": lines])
        let out = run([daily(category: .water)], pack: p, horizon: 10)
        for pair in zip(out, out.dropFirst()) {
            XCTAssertNotEqual(pair.0.lineID, pair.1.lineID)
        }
    }
}
