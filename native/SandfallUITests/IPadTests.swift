import XCTest

/// N15: the iPad. Landscape screens (title, gallery, a level, pause, the win card) and the hardware keyboard:
/// ⌘P pauses, ⌘G goes back to the gallery. Skipped on iPhone.
final class IPadTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    @MainActor
    func testLandscapeAndKeyboard() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13", "-revealAuto"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-title", in: self)

        any["play"].tap()
        XCTAssertTrue(app.pickCards.firstMatch.waitForExistence(timeout: 15), "the choice of what's next")
        Thread.sleep(forTimeInterval: 1.4)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-choose", in: self)
        let n = app.pickFirst()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "the level opens")
        Thread.sleep(forTimeInterval: 1.2)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-level", in: self)

        // ⌘P pauses; the sheet shows every button
        app.typeKey("p", modifierFlags: .command)
        if !app.buttons["Resume"].waitForExistence(timeout: 5) {
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "dbg-pause", in: self)
            XCTFail("⌘P pauses")
            app.buttons["Pause"].tap()
        }
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5), "paused")
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertTrue(app.buttons["Back to gallery"].isHittable, "the pause sheet isn't cut off")
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-pause", in: self)
        app.buttons["Resume"].tap()
        Thread.sleep(forTimeInterval: 0.6)

        // ⌘G: back to the gallery
        app.typeKey("g", modifierFlags: .command)
        XCTAssertTrue(any["frame-\(n)"].waitForExistence(timeout: 10), "⌘G goes back to the room's wall")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-gallery", in: self)
        app.buttons["Gallery"].firstMatch.tap()
        XCTAssertTrue(any["world-0"].waitForExistence(timeout: 10), "the Gallery of rooms")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-rooms", in: self)
        app.terminate()

        // the win card, centred, not stretched
        app.launchArguments = ["-board", "0", "-win", "-fresh", "-done", "0", "-revealAuto"]
        app.launch()
        XCTAssertTrue(app.buttons["Next painting"].waitForExistence(timeout: 20), "win card")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "land-win", in: self)
        app.terminate()

        // a tray level and a bonus level, on their side
        for (n, name) in [(2, "land-blocks"), (12, "land-bonus")] {
            app.launchArguments = ["-board", "\(n)", "-fresh", "-revealAuto"]
            app.launch()
            XCTAssertTrue(any["board"].waitForExistence(timeout: 15))
            Thread.sleep(forTimeInterval: 1.0)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: name, in: self)
            app.terminate()
        }
    }
}
