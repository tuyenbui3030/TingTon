import XCTest
@testable import TingTon

final class OfficeRoutineTests: XCTestCase {
    private let profile = OfficeProfile.default

    func testDefaultProfileCountAndAnchors() {
        let out = OfficeRoutineGenerator.generate(from: profile)
        XCTAssertEqual(out.count, 3 + 2 * 5)

        func time(_ c: VoiceCategory) -> [TimeOfDay] { out.filter { $0.category == c }.map { $0.time } }
        XCTAssertEqual(time(.startWork), [TimeOfDay(hour: 9, minute: 0)])
        XCTAssertEqual(time(.lunch), [TimeOfDay(hour: 12, minute: 0)])
        XCTAssertEqual(time(.endWork), [TimeOfDay(hour: 17, minute: 30)])
    }

    func testSortedAndNoDuplicateMinutes() {
        let out = OfficeRoutineGenerator.generate(from: profile)
        XCTAssertEqual(out.map { $0.time }, out.map { $0.time }.sorted())
        XCTAssertEqual(Set(out.map { $0.time.minutesSinceMidnight }).count, out.count)
    }

    func testActivitiesInsideBlocks() {
        let out = OfficeRoutineGenerator.generate(from: profile)
        let morning = (9 * 60)..<(12 * 60)
        let afternoon = (13 * 60)..<(17 * 60 + 30)
        for activity in VoiceCategory.officeActivities {
            let times = out.filter { $0.category == activity }.map { $0.time.minutesSinceMidnight }.sorted()
            XCTAssertEqual(times.count, 2, "\(activity)")
            XCTAssertTrue(morning.contains(times[0]) && times[0] > 9 * 60, "\(activity) morning \(times[0])")
            XCTAssertTrue(afternoon.contains(times[1]) && times[1] > 13 * 60, "\(activity) afternoon \(times[1])")
            XCTAssertEqual(times[0] % 5, 0)
            XCTAssertEqual(times[1] % 5, 0)
        }
    }

    func testEvenSpacingMorning() {
        let out = OfficeRoutineGenerator.generate(from: profile)
        let morning = out.filter { VoiceCategory.officeActivities.contains($0.category) && $0.time.hour < 12 }
        XCTAssertEqual(morning.map { $0.time.minutesSinceMidnight }, [570, 600, 630, 660, 690])
    }

    func testSubsetOfActivities() {
        var p = profile
        p.activities = [.water, .eyes]
        let out = OfficeRoutineGenerator.generate(from: p)
        XCTAssertEqual(out.count, 3 + 2 * 2)
        XCTAssertEqual(Set(out.map { $0.category }), [.startWork, .lunch, .endWork, .water, .eyes])
    }

    func testNoActivitiesOnlyAnchors() {
        var p = profile
        p.activities = []
        XCTAssertEqual(OfficeRoutineGenerator.generate(from: p).count, 3)
    }

    func testDaysAndDefaultsPropagate() {
        var p = profile
        p.days = [.monday, .wednesday]
        for r in OfficeRoutineGenerator.generate(from: p) {
            XCTAssertEqual(r.recurrence, .weekly(days: [.monday, .wednesday]))
            XCTAssertEqual(r.notificationMode, .voice)
            XCTAssertEqual(r.sound, .voicePack)
            XCTAssertEqual(r.symbol, r.category.symbol)
            XCTAssertEqual(r.title, r.category.defaultTitle)
            XCTAssertTrue(r.enabled)
        }
    }

    func testTightBlockDropsInsteadOfOverflowing() {
        var p = profile
        p.workStart = TimeOfDay(hour: 9, minute: 0)
        p.lunchStart = TimeOfDay(hour: 9, minute: 15) // only 5-min grid slots 9:05, 9:10 inside
        for r in OfficeRoutineGenerator.generate(from: p) where VoiceCategory.officeActivities.contains(r.category) && r.time.hour < 12 {
            XCTAssertTrue(r.time > p.workStart && r.time < p.lunchStart)
        }
        XCTAssertEqual(Set(OfficeRoutineGenerator.generate(from: p).map { $0.time.minutesSinceMidnight }).count,
                       OfficeRoutineGenerator.generate(from: p).count)
    }
}
