import XCTest
@testable import TingTon

final class ReminderSymbolTests: XCTestCase {
    func testDefaultSymbolIsCategorySymbol() {
        let r = Reminder(title: "Nước", category: .water, time: TimeOfDay(hour: 9, minute: 0))
        XCTAssertEqual(r.symbol, VoiceCategory.water.symbol)
        let g = Reminder(title: "X", time: TimeOfDay(hour: 9, minute: 0))
        XCTAssertEqual(g.symbol, "bell.fill")
    }

    func testExplicitSymbolKept() {
        let r = Reminder(title: "Thuốc", symbol: "pill.fill", time: TimeOfDay(hour: 9, minute: 0))
        XCTAssertEqual(r.symbol, "pill.fill")
    }

    func testDecodesV10JSONWithEmojiAndNoSymbol() throws {
        let id = UUID().uuidString
        let json = """
        {"id":"\(id)","title":"Uống nước","emoji":"💧","category":"water",
         "time":{"hour":10,"minute":0},"recurrence":{"daily":{}},
         "notificationMode":"voice","sound":{"voicePack":{}},"enabled":true,"createdAt":0}
        """
        let r = try JSONDecoder().decode(Reminder.self, from: Data(json.utf8))
        XCTAssertEqual(r.symbol, VoiceCategory.water.symbol)
        XCTAssertEqual(r.title, "Uống nước")
    }

    func testEncodeDecodeRoundTripKeepsSymbol() throws {
        let r = Reminder(title: "Thuốc", symbol: "pill.fill", category: .generic,
                         time: TimeOfDay(hour: 8, minute: 30), recurrence: .weekly(days: Weekday.workdays))
        let back = try JSONDecoder().decode(Reminder.self, from: JSONEncoder().encode(r))
        XCTAssertEqual(back, r)
    }

    func testSymbolChoicesAndNames() {
        XCTAssertEqual(Reminder.symbolChoices.count, 30)
        XCTAssertEqual(Set(Reminder.symbolChoices).count, 30)
        XCTAssertEqual(Weekday.monday.fullName, "Thứ Hai")
        XCTAssertEqual(Weekday.sunday.fullName, "Chủ Nhật")
        XCTAssertEqual(NotificationMode.quiet.symbol, "moon")
    }
}
