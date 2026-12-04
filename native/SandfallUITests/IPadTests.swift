import XCTest

/// N15: the iPad. Landscape screens (title, gallery, a level, pause, the win card) and the hardware keyboard:
/// Esc pauses, ⌘G goes back to the gallery, Return on the title continues. Skipped on iPhone.
final class IPadTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    @MainActor
    func testLandscapeAndKeyboard() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-title", in: self)

        // Return = Continue
        app.typeKey(XCUIKeyboardKey.return, modifierFlags: [])
        if !any["frame-14"].waitForExistence(timeout: 8) {
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "dbg-return", in: self)
            XCTFail("Return opens the gallery")
            any["play"].tap()
        }
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "the gallery")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-gallery", in: self)

        any["frame-14"].tap()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "the level opens")
        Thread.sleep(forTimeInterval: 1.2)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-level", in: self)

        // Esc pauses; the sheet shows every button
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5), "Esc pauses")
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertTrue(app.buttons["Back to gallery"].isHittable, "the pause sheet isn't cut off")
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-pause", in: self)
        app.buttons["Resume"].tap()
        Thread.sleep(forTimeInterval: 0.6)

        // ⌘G: back to the gallery
        app.typeKey("g", modifierFlags: .command)
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "⌘G goes back to the gallery")
        app.terminate()

        // the win card, centred, not stretched
        app.launchArguments = ["-board", "0", "-win", "-fresh", "-done", "0"]
        app.launch()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 20), "win card")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-win", in: self)
        app.terminate()

        // a tray level and a bonus level, on their side
        for (n, name) in [(2, "land-blocks"), (8, "land-bonus")] {
            app.launchArguments = ["-board", "\(n)", "-fresh"]
            app.launch()
            XCTAssertTrue(any["board"].waitForExistence(timeout: 15))
            Thread.sleep(forTimeInterval: 1.0)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: name, in: self)
            app.terminate()
        }
    }
}
