import XCTest

/// N13: the screens at the largest accessibility text size (QUALITY.md 3: nothing clips or overlaps), the settings
/// form, and a level with colour patterns on.
final class AccessibilityTests: XCTestCase {
    static let biggest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testLargestText() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13", "-revealAuto"] + Self.biggest
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-title", in: self)
        app.openRoom(0)
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-gallery", in: self)
        app.buttons["Settings"].tap()
        XCTAssertTrue(any["setting-sound"].waitForExistence(timeout: 10), "settings form")   // the first row: lower ones may be off screen at this size
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-settings", in: self)
        app.buttons["Done"].tap()
        app.buttons["Gallery"].firstMatch.tap()
        XCTAssertTrue(any["world-0"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-worlds", in: self)
        app.terminate()

        app.launchArguments = ["-fresh", "-board", "14", "-still", "-win"] + Self.biggest
        app.launch()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-win", in: self)
        app.terminate()

        app.launchArguments = ["-fresh", "-board", "14", "-still"] + Self.biggest
        app.launch()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15))
        app.buttons["Pause"].tap()
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "ax-pause", in: self)
        app.terminate()
    }

    @MainActor
    func testColourPatterns() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-patterns", "-board", "0", "-still"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "patterns-belt", in: self)
        app.terminate()
        // a blocks level (pots with rims) and a slide level (jars with lids)
        app.launchArguments = ["-fresh", "-patterns", "-board", "14", "-still"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "patterns-tray", in: self)
        app.terminate()
    }
}
