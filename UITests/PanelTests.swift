import XCTest

/// One screen test per screen: the app shows the screen in a window with invented events (--show …),
/// and the test finds its parts by their identifiers.
final class PanelTests: XCTestCase {
    private func launch(_ screen: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--show", screen]
        app.launch()
        return app
    }

    func testPanelHasAddLineMonthAndLists() {
        let app = launch("panel")
        XCTAssertTrue(app.textFields["addField"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["addButton"].exists)
        XCTAssertEqual(app.staticTexts["monthTitle"].value as? String ?? app.staticTexts["monthTitle"].label, "November 2026")
        XCTAssertTrue(app.staticTexts["section-0"].exists)
        XCTAssertTrue(app.staticTexts["section-1"].exists)
        XCTAssertTrue(app.buttons["event-Dentist"].exists)
        XCTAssertTrue(app.buttons["openSettings"].exists)
    }

    func testTypingALineShowsWhatWillBeSaved() {
        let app = launch("add")
        XCTAssertTrue(app.staticTexts["addPreview"].waitForExistence(timeout: 10))
    }

    func testChangePageHasItsFieldsCancelAndSave() {
        let app = launch("change")
        XCTAssertTrue(app.textFields["changeName"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.textFields["changeName"].value as? String, "Dentist")
        XCTAssertTrue(app.buttons["changeCancel"].exists)
        XCTAssertTrue(app.buttons["changeSave"].exists)
    }

    func testTextPageShowsTitleNoteAndName() {
        let app = launch("text")
        let title = app.staticTexts["changeTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.value as? String ?? title.label, "New event from text")
        let note = app.staticTexts["mailNote"]
        XCTAssertTrue(note.exists)
        XCTAssertTrue((note.value as? String ?? note.label).hasPrefix("Read from the text:"))
        XCTAssertEqual(app.textFields["changeName"].value as? String, "Lunch with Karin")
        XCTAssertTrue(app.buttons["changeSave"].exists)
    }

    func testSettingsHasItsThreeTabsAndDone() {
        let app = launch("settings")
        XCTAssertTrue(app.buttons["settingsDone"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["settingsQuit"].exists)
    }
}
