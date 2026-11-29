import XCTest

final class LockLexUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testLaunchAndPreview() {
        let app = XCUIApplication()
        app.launch()
        let language = app.descendants(matching: .any).matching(identifier: "languagePicker").firstMatch
        let level = app.descendants(matching: .any).matching(identifier: "levelPicker").firstMatch
        let preview = app.descendants(matching: .any).matching(identifier: "wallpaperPreview").firstMatch
        XCTAssertTrue(language.waitForExistence(timeout: 20))
        XCTAssertTrue(level.exists)
        XCTAssertTrue(preview.exists)
        XCTAssertTrue(app.staticTexts["Georgian"].exists || language.label.contains("Georgian") || (language.value as? String)?.contains("Georgian") == true || language.staticTexts["Georgian"].exists)
        XCTAssertTrue(app.staticTexts["Level 1"].exists || level.label.contains("Level 1") || (level.value as? String)?.contains("Level 1") == true || level.staticTexts["Level 1"].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "LockLex-main-screen"
        attachment.lifetime = .keepAlways
        add(attachment)
        preview.tap()
        let close = app.buttons["closeFullScreenPreview"]
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Simulated lock screen"].exists)
        close.tap()
        for _ in 0..<5 {
            if app.staticTexts["Automatic lock screen setup"].isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(app.staticTexts["Automatic lock screen setup"].exists)
        XCTAssertTrue(app.buttons["Open Shortcuts"].exists)
        let setup = XCTAttachment(screenshot: app.screenshot())
        setup.name = "LockLex-shortcuts-setup"
        setup.lifetime = .keepAlways
        add(setup)
        app.terminate()
        app.launch()
        XCTAssertTrue(preview.waitForExistence(timeout: 20))
    }
}
