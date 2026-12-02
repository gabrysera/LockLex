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
        for _ in 0..<5 {
            if preview.isHittable { break }
            app.swipeUp()
        }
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
        let lock = XCTAttachment(screenshot: app.screenshot())
        lock.name = "LockLex-full-screen-design"
        lock.lifetime = .keepAlways
        add(lock)
        close.tap()
        let full = XCTAttachment(screenshot: app.screenshot())
        full.name = "LockLex-main-with-save"
        full.lifetime = .keepAlways
        add(full)
        for _ in 0..<5 {
            if app.descendants(matching: .any).matching(identifier: "applyWallpaperNow").firstMatch.isHittable { break }
            app.swipeDown()
        }
        let apply = app.buttons["applyWallpaperNow"]
        XCTAssertTrue(apply.exists)
        apply.tap()
        XCTAssertTrue(app.buttons["runWallpaperShortcut"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Add LockLex shortcut"].exists)
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "wallpaperHelp").firstMatch.exists)
        XCTAssertFalse(app.buttons["Reset setup status"].exists)
        XCTAssertFalse(app.buttons["Save wallpaper to Photos"].exists)
        let setup = XCTAttachment(screenshot: app.screenshot())
        setup.name = "LockLex-guided-setup"
        setup.lifetime = .keepAlways
        add(setup)
        app.buttons["Not now"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(preview.waitForExistence(timeout: 20))
    }

    func testSaveDeckSelection() {
        let app = XCUIApplication()
        app.launch()
        let active = app.descendants(matching: .any).matching(identifier: "activeDeck").firstMatch
        let language = app.descendants(matching: .any).matching(identifier: "languagePicker").firstMatch
        let save = app.buttons["saveDeck"]
        XCTAssertTrue(active.waitForExistence(timeout: 20))
        // Start from Georgian even if a previous run persisted a different deck.
        language.tap()
        app.buttons["Georgian"].tap()
        if save.isEnabled { save.tap() }
        XCTAssertTrue(active.label.contains("Georgian"))
        language.tap()
        app.buttons["Turkish"].tap()
        XCTAssertTrue(active.label.contains("Georgian"))
        XCTAssertTrue(save.isEnabled)
        app.terminate()
        app.launch()
        XCTAssertTrue(active.waitForExistence(timeout: 20))
        XCTAssertTrue(active.label.contains("Georgian"))
        language.tap()
        app.buttons["Turkish"].tap()
        let level = app.descendants(matching: .any).matching(identifier: "levelPicker").firstMatch
        level.tap()
        app.buttons["Level 2"].tap()
        save.tap()
        XCTAssertTrue(active.label.contains("Turkish") && active.label.contains("Level 2"))
        app.terminate()
        app.launch()
        XCTAssertTrue(active.waitForExistence(timeout: 20))
        XCTAssertTrue(active.label.contains("Turkish") && active.label.contains("Level 2"))
        // Restore the default for other UI tests.
        language.tap()
        app.buttons["Georgian"].tap()
        save.tap()
    }
}
