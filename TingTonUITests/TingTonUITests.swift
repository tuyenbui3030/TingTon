import XCTest

final class TingTonUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-UITesting"]
        app.launch()
    }

    // MARK: - Helpers

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func scrollUntilVisible(_ el: XCUIElement, maxSwipes: Int = 8) {
        var n = 0
        while !(el.exists && el.isHittable) && n < maxSwipes {
            app.swipeUp()
            n += 1
        }
    }

    private func createReminder(title: String) {
        let add = app.buttons["addReminderButton"].exists ? app.buttons["addReminderButton"] : app.buttons["emptyStateAddButton"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        let field = app.textFields["titleField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(title)
        let save = app.buttons["saveButton"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()
        XCTAssertTrue(element("reminderRow_\(title)").waitForExistence(timeout: 5))
    }

    // MARK: - Tests

    func testCreateReminder() throws {
        createReminder(title: "Review PR")
        XCTAssertTrue(element("reminderRow_Review PR").exists)
    }

    func testEditReminder() throws {
        createReminder(title: "Review PR")
        element("reminderRow_Review PR").tap()

        let field = app.textFields["titleField"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "Review PR".count))
        field.typeText("Deploy")
        app.buttons["saveButton"].tap()

        XCTAssertTrue(element("reminderRow_Deploy").waitForExistence(timeout: 5))
        XCTAssertFalse(element("reminderRow_Review PR").exists)
    }

    func testDeleteReminder() throws {
        createReminder(title: "Review PR")
        element("reminderRow_Review PR").tap()

        XCTAssertTrue(app.textFields["titleField"].waitForExistence(timeout: 5))
        let delete = app.buttons["deleteButton"]
        scrollUntilVisible(delete)
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()

        let confirmById = app.buttons["confirmDeleteButton"].firstMatch
        let confirmByLabel = app.buttons["Xoá"].firstMatch
        if confirmById.waitForExistence(timeout: 3) {
            confirmById.tap()
        } else {
            XCTAssertTrue(confirmByLabel.waitForExistence(timeout: 3))
            confirmByLabel.tap()
        }

        let row = element("reminderRow_Review PR")
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: row)
        waitForExpectations(timeout: 5)
    }

    func testToggleReminder() throws {
        createReminder(title: "Review PR")
        let toggle = app.switches["reminderToggle_Review PR"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.tap()
        if (toggle.value as? String) == "1" {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        let off = NSPredicate(format: "value == '0'")
        expectation(for: off, evaluatedWith: toggle)
        waitForExpectations(timeout: 5)
    }

    func testCreateOfficeModeRoutine() throws {
        let officeButton = app.buttons["officeModeButton"].exists ? app.buttons["officeModeButton"] : app.buttons["emptyStateOfficeButton"]
        XCTAssertTrue(officeButton.waitForExistence(timeout: 5))
        officeButton.tap()

        let generate = app.buttons["officeGenerateButton"]
        XCTAssertTrue(generate.waitForExistence(timeout: 5))
        generate.tap()

        let save = app.buttons["officeSaveButton"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        save.tap()

        // At least 5 distinct routine rows should exist (scroll the home list if needed).
        let titles = ["Uống nước", "Vào việc", "Ăn trưa", "Tan làm", "Nghỉ mắt"]
        var found = Set<String>()
        for _ in 0..<10 {
            for t in titles where element("reminderRow_\(t)").exists {
                found.insert(t)
            }
            if found.count >= 5 { break }
            app.swipeUp()
        }
        XCTAssertTrue(element("reminderRow_Uống nước").exists || found.contains("Uống nước"))
        XCTAssertGreaterThanOrEqual(found.count, 5)
    }
}
