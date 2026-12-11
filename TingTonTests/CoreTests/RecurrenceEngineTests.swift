import XCTest
@testable import TingTon

final class RecurrenceEngineTests: XCTestCase {
    private let cal = TestCal.calendar
    private let nine = TimeOfDay(hour: 9, minute: 0)

    private func reminder(_ recurrence: Recurrence, time: TimeOfDay? = nil) -> Reminder {
        Reminder(title: "T", emoji: "💧", time: time ?? nine, recurrence: recurrence)
    }

    func testFixtureIsMonday() {
        XCTAssertEqual(cal.component(.weekday, from: TestCal.monday()), 2)
    }

    func testDaily() {
        let r = reminder(.daily)
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.date(2026, 12, 10), calendar: cal)
        XCTAssertEqual(out, [TestCal.date(2026, 12, 7, 9), TestCal.date(2026, 12, 8, 9), TestCal.date(2026, 12, 9, 9)])
    }

    func testWeeklyWorkdaysSkipsWeekend() {
        let r = reminder(.weekly(days: Weekday.workdays))
        // Fri 11/12 00:00 → Mon 14/12 23:59
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.date(2026, 12, 11), through: TestCal.date(2026, 12, 14, 23, 59), calendar: cal)
        XCTAssertEqual(out, [TestCal.date(2026, 12, 11, 9), TestCal.date(2026, 12, 14, 9)])
    }

    func testOncePastGivesNone() {
        let r = reminder(.once(day: TestCal.date(2026, 12, 1)))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.date(2026, 12, 20), calendar: cal)
        XCTAssertTrue(out.isEmpty)
    }

    func testOnceFutureGivesOne() {
        let r = reminder(.once(day: TestCal.date(2026, 12, 10)))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.date(2026, 12, 20), calendar: cal)
        XCTAssertEqual(out, [TestCal.date(2026, 12, 10, 9)])
    }

    func testOnceTodayAlreadyPassedGivesNone() {
        let r = reminder(.once(day: TestCal.monday()))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(10), through: TestCal.date(2026, 12, 20), calendar: cal)
        XCTAssertTrue(out.isEmpty)
    }

    func testIntervalHourlyFourPerDay() {
        let r = reminder(.interval(minutes: 60, until: TimeOfDay(hour: 12, minute: 0), days: Set(Weekday.allCases)))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.monday(23, 59), calendar: cal)
        XCTAssertEqual(out, [TestCal.monday(9), TestCal.monday(10), TestCal.monday(11), TestCal.monday(12)])
    }

    func testIntervalRespectsDays() {
        let r = reminder(.interval(minutes: 60, until: TimeOfDay(hour: 12, minute: 0), days: [.tuesday]))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.date(2026, 12, 9), calendar: cal)
        XCTAssertEqual(out.count, 4)
        XCTAssertTrue(out.allSatisfy { cal.component(.weekday, from: $0) == 3 })
    }

    func testIntervalUntilBeforeTimeOnlyFiresOnce() {
        let r = reminder(.interval(minutes: 30, until: TimeOfDay(hour: 8, minute: 0), days: Set(Weekday.allCases)))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.monday(23, 59), calendar: cal)
        XCTAssertEqual(out, [TestCal.monday(9)])
    }

    func testIntervalMinutesBelowFiveClampedToFive() {
        let r = reminder(.interval(minutes: 1, until: TimeOfDay(hour: 9, minute: 20), days: Set(Weekday.allCases)))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.monday(23, 59), calendar: cal)
        XCTAssertEqual(out.count, 5) // 9:00 9:05 9:10 9:15 9:20
    }

    func testEmptyWeeklyNeverFires() {
        let r = reminder(.weekly(days: []))
        let out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(), through: TestCal.date(2027, 1, 7), calendar: cal)
        XCTAssertTrue(out.isEmpty)
        XCTAssertNil(RecurrenceEngine.nextOccurrence(of: r, after: TestCal.monday(), calendar: cal))
    }

    func testNextOccurrenceIsStrictlyAfter() {
        let r = reminder(.daily)
        XCTAssertEqual(RecurrenceEngine.nextOccurrence(of: r, after: TestCal.monday(8, 59), calendar: cal), TestCal.monday(9))
        XCTAssertEqual(RecurrenceEngine.nextOccurrence(of: r, after: TestCal.monday(9), calendar: cal), TestCal.date(2026, 12, 8, 9))
    }

    func testNextOccurrenceFindsFarFutureOnce() {
        let r = reminder(.once(day: TestCal.date(2027, 6, 1)))
        XCTAssertEqual(RecurrenceEngine.nextOccurrence(of: r, after: TestCal.monday(), calendar: cal), TestCal.date(2027, 6, 1, 9))
    }

    func testRangeBoundaries() {
        let r = reminder(.daily)
        // start excluded
        var out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(9), through: TestCal.date(2026, 12, 8, 8), calendar: cal)
        XCTAssertTrue(out.isEmpty)
        // end included
        out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(8), through: TestCal.monday(9), calendar: cal)
        XCTAssertEqual(out, [TestCal.monday(9)])
        // empty / inverted range
        out = RecurrenceEngine.occurrences(of: r, after: TestCal.monday(9), through: TestCal.monday(9), calendar: cal)
        XCTAssertTrue(out.isEmpty)
    }

    func testDisplayNames() {
        XCTAssertEqual(Recurrence.daily.displayName, "Mỗi ngày")
        XCTAssertEqual(Recurrence.weekly(days: Weekday.workdays).displayName, "T2–T6")
        XCTAssertEqual(Recurrence.weekly(days: Weekday.weekend).displayName, "Cuối tuần")
        XCTAssertEqual(Recurrence.weekly(days: [.friday, .monday, .wednesday]).displayName, "T2, T4, T6")
        XCTAssertEqual(Recurrence.interval(minutes: 60, until: TimeOfDay(hour: 17, minute: 0), days: Weekday.workdays).displayName,
                       "Mỗi 60 phút → 17:00 · T2–T6")
        XCTAssertFalse(Recurrence.once(day: TestCal.monday()).isRepeating)
        XCTAssertTrue(Recurrence.daily.isRepeating)
    }

    func testRecurrenceCodableRoundTrip() throws {
        let values: [Recurrence] = [
            .once(day: TestCal.monday()), .daily, .weekly(days: Weekday.workdays),
            .interval(minutes: 45, until: TimeOfDay(hour: 18, minute: 0), days: Weekday.weekend)
        ]
        for v in values {
            let data = try JSONEncoder().encode(v)
            XCTAssertEqual(try JSONDecoder().decode(Recurrence.self, from: data), v)
        }
    }
}
