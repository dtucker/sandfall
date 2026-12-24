import XCTest

/// N9: the level screen. A first-time level with its tip and hint, the pause sheet, the win card
/// and on to the next, and a bonus level with its tool bar.
final class LevelScreenTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testLevelScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-board", "1", "-fresh", "-revealAuto"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.5)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "level-tip", in: self)
        app.buttons["Pause"].tap()
        XCTAssertTrue(app.buttons["Resume"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "pause", in: self)
        app.buttons["Resume"].tap()
        app.terminate()

        // The win card, shown straight away (-win). Playing a level to its end is BoardMotionTests' job; waiting
        // for it here meant polling the UI while the sand ran, which timed out on the bigger simulators.
        app.launchArguments = ["-board", "0", "-win", "-fresh", "-done", "0", "-revealAuto"]   // level 0 counted, so Next opens level 1
        app.launch()
        let next = app.buttons["Next painting"]   // the guided start (N24)
        XCTAssertTrue(next.waitForExistence(timeout: 20), "win card")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "win", in: self)
        next.tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] '2 of'")).firstMatch.waitForExistence(timeout: 15), "next level")
        app.terminate()

        app.launchArguments = ["-board", "12", "-fresh", "-revealHold", "60"]   // a tilt level (12 since the museum worlds)
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["reveal"].waitForExistence(timeout: 30), "the intro")
        Thread.sleep(forTimeInterval: 1.0)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "bonus-plaque", in: self)   // plaque where the pots go
        app.swipePlaqueOff()
        Thread.sleep(forTimeInterval: 3.5)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "bonus-level", in: self)
        app.terminate()
    }

    /// N23: hold to find, on a belt (level 9, two close shades), a slide tray and a tilt level.
    @MainActor
    func testHoldToFind() {
        let app = XCUIApplication()
        for (n, name) in [(8, "hold-belt"), (1, "hold-slide"), (12, "hold-tilt")] {
            app.launchArguments = ["-board", "\(n)", "-fresh", "-noreveal", "-notips", "-holdShot"]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 30))
            Thread.sleep(forTimeInterval: 1.5)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: name, in: self)
            app.terminate()
        }
        // the tip that teaches it, on level 9
        app.launchArguments = ["-board", "8", "-fresh", "-noreveal", "-holdTip"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 30))
        Thread.sleep(forTimeInterval: 1.5)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "hold-tip", in: self)
        app.terminate()
    }
}