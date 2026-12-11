import XCTest
@testable import TingTon

final class QuietHoursTests: XCTestCase {
    private let cal = TestCal.calendar

    private func t(_ h: Int, _ m: Int = 0) -> TimeOfDay { TimeOfDay(hour: h, minute: m) }

    func testNormalWindow() {
        let w = QuietWindow(start: t(12), end: t(14))
        XCTAssertFalse(w.contains(t(11, 59)))
        XCTAssertTrue(w.contains(t(12)))
        XCTAssertTrue(w.contains(t(13, 59)))
        XCTAssertFalse(w.contains(t(14)))
    }

    func testOvernightWindow() {
        let w = QuietWindow(start: t(22), end: t(8))
        XCTAssertTrue(w.contains(t(22)))
        XCTAssertTrue(w.contains(t(23, 30)))
        XCTAssertTrue(w.contains(t(0)))
        XCTAssertTrue(w.contains(t(7, 59)))
        XCTAssertFalse(w.contains(t(8)))
        XCTAssertFalse(w.contains(t(12)))
        XCTAssertFalse(w.contains(t(21, 59)))
        XCTAssertEqual(w.displayName, "22:00 – 08:00")
    }

    func testStartEqualsEndIsEmpty() {
        let w = QuietWindow(start: t(9), end: t(9))
        XCTAssertFalse(w.contains(t(9)))
        XCTAssertFalse(w.contains(t(0)))
    }

    func testIsInQuietHoursIgnoresDisabledWindow() {
        var s = AppSettings()
        s.quietWindows = [QuietWindow(start: t(22), end: t(8), enabled: false)]
        XCTAssertFalse(s.isInQuietHours(TestCal.monday(23), calendar: cal))
        s.quietWindows[0].enabled = true
        XCTAssertTrue(s.isInQuietHours(TestCal.monday(23), calendar: cal))
        XCTAssertFalse(s.isInQuietHours(TestCal.monday(12), calendar: cal))
    }

    func testIsSilenced() {
        var s = AppSettings()
        XCTAssertFalse(s.isSilenced(at: TestCal.monday(9)))
        s.silencedUntil = TestCal.monday(10)
        XCTAssertTrue(s.isSilenced(at: TestCal.monday(9)))
        XCTAssertFalse(s.isSilenced(at: TestCal.monday(10)))
    }

    private func effective(_ base: NotificationMode, at date: Date, _ s: AppSettings,
                           busy: [DateInterval] = []) -> (mode: NotificationMode, reason: OverrideReason?)? {
        NotificationPlanner.effectiveMode(base: base, at: date, settings: s, busy: busy, calendar: cal)
    }

    func testEffectiveModeNoOverrides() {
        let r = effective(.voice, at: TestCal.monday(10), AppSettings())
        XCTAssertEqual(r?.mode, .voice)
        XCTAssertNil(r?.reason)
    }

    func testEffectiveModeSilenced() {
        var s = AppSettings()
        s.silencedUntil = TestCal.monday(11)
        let r = effective(.voice, at: TestCal.monday(10), s)
        XCTAssertEqual(r?.mode, .silent)
        XCTAssertEqual(r?.reason, .silenced)
        // after silence ended
        XCTAssertEqual(effective(.voice, at: TestCal.monday(11), s)?.mode, .voice)
    }

    func testEffectiveModeMeeting() {
        let busy = [DateInterval(start: TestCal.monday(10), end: TestCal.monday(11))]
        let r = effective(.voice, at: TestCal.monday(10, 30), AppSettings(), busy: busy)
        XCTAssertEqual(r?.mode, .silent)
        XCTAssertEqual(r?.reason, .meeting)
        XCTAssertEqual(effective(.voice, at: TestCal.monday(11), AppSettings(), busy: busy)?.mode, .voice)
    }

    func testEffectiveModeQuietHours() {
        var s = AppSettings()
        s.quietWindows = [QuietWindow(start: t(22), end: t(8))]
        let r = effective(.voice, at: TestCal.monday(23), s)
        XCTAssertEqual(r?.mode, .quiet)
        XCTAssertEqual(r?.reason, .quietHours)
    }

    func testEffectiveModeSkipPolicy() {
        var s = AppSettings()
        s.quietWindows = [QuietWindow(start: t(22), end: t(8))]
        s.quietPolicy = .skip
        XCTAssertNil(effective(.voice, at: TestCal.monday(23), s))
        XCTAssertNotNil(effective(.voice, at: TestCal.monday(12), s))
    }

    func testEffectiveModeOrderingSilencedBeforeMeetingBeforeQuiet() {
        var s = AppSettings()
        s.silencedUntil = TestCal.monday(23, 59)
        s.quietWindows = [QuietWindow(start: t(22), end: t(8))]
        let busy = [DateInterval(start: TestCal.monday(22), end: TestCal.monday(23, 59))]
        let r = effective(.voice, at: TestCal.monday(23), s, busy: busy)
        XCTAssertEqual(r?.mode, .quiet)
        XCTAssertEqual(r?.reason, .silenced) // first applicable override wins the reason
    }

    func testBaseQuietIsNeverRaised() {
        var s = AppSettings()
        s.silencedUntil = TestCal.monday(23)
        let busy = [DateInterval(start: TestCal.monday(9), end: TestCal.monday(11))]
        let r = effective(.quiet, at: TestCal.monday(10), s, busy: busy)
        XCTAssertEqual(r?.mode, .quiet)
        XCTAssertNil(r?.reason)
        XCTAssertEqual(effective(.silent, at: TestCal.monday(10), s)?.mode, .silent)
    }

    func testCapped() {
        XCTAssertEqual(NotificationMode.voice.capped(at: .silent), .silent)
        XCTAssertEqual(NotificationMode.quiet.capped(at: .silent), .quiet)
        XCTAssertEqual(NotificationMode.silent.capped(at: .quiet), .quiet)
    }
}
