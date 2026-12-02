import XCTest

final class LockLexUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testPreviewAndAlbumSetup() {
        let app = XCUIApplication()
        app.launchArguments = ["-LockLexAlbumUITest", "-photoSetupAlbumID", "", "-deckID", "ka-1"]
        app.launch()
        let language = app.descendants(matching: .any).matching(identifier: "languagePicker").firstMatch
        let preview = app.descendants(matching: .any).matching(identifier: "wallpaperPreview").firstMatch
        XCTAssertTrue(language.waitForExistence(timeout: 20))
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "levelPicker").firstMatch.exists)
        for _ in 0..<5 { if preview.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(preview.exists)
        preview.tap()
        XCTAssertTrue(app.buttons["closeFullScreenPreview"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Simulated lock screen"].exists)
        let full = XCTAttachment(screenshot: app.screenshot())
        full.name = "LockLex-full-screen-preview"
        full.lifetime = .keepAlways
        add(full)
        app.buttons["closeFullScreenPreview"].tap()
        let save = app.buttons["saveDeck"]
        for _ in 0..<5 { if save.isHittable { break }; app.swipeDown() }
        save.tap()
        XCTAssertTrue(app.staticTexts["Your album is ready"].waitForExistence(timeout: 10))
        let setup = XCTAttachment(screenshot: app.screenshot())
        setup.name = "LockLex-album-setup"
        setup.lifetime = .keepAlways
        add(setup)
        let done = app.buttons["finishAlbumSetup"]
        if !done.isHittable { app.swipeUp() }
        done.tap()
        XCTAssertTrue(language.waitForExistence(timeout: 10))
        language.tap()
        app.buttons["Turkish"].tap()
        save.tap()
        XCTAssertTrue(app.staticTexts["Active: Turkish Level 1"].waitForExistence(timeout: 10) ||
            app.descendants(matching: .any).matching(identifier: "activeDeck").firstMatch.label.contains("Turkish"))
        XCTAssertFalse(app.staticTexts["Your album is ready"].exists)
    }
}
