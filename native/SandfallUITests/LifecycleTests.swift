import XCTest

/// N17 (QUALITY 2): the level that was open comes back after iOS ends the app in the background, and pushed screens
/// swipe back from the left edge even though they hide the navigation bar.
final class LifecycleTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testLevelComesBackAfterTermination() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-reopenTest", "-done", "0-13", "-notips"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["play"].waitForExistence(timeout: 15))
        any["play"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "gallery")
        any["frame-14"].tap()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "the level opens")
        Thread.sleep(forTimeInterval: 1)

        // to the Home Screen (iOS saves the scene's state), then iOS ends the app
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        app.terminate()

        app.launch()
        XCTAssertTrue(any["board"].waitForExistence(timeout: 20), "the same level is open again")
        Thread.sleep(forTimeInterval: 1)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "reopened-level", in: self)

        // and it closes into its gallery, as if it had never gone away
        app.buttons["Gallery"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "back in the world's gallery")
    }

    @MainActor
    func testEdgeSwipeBack() {
        let app = XCUIApplication()
        app.launchArguments = ["-fresh", "-done", "0-13", "-notips"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["play"].waitForExistence(timeout: 15))
        any["play"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10), "gallery")
        Thread.sleep(forTimeInterval: 1)

        // gallery → worlds list (a synthesized edge drag sometimes doesn't register on a busy simulator: two tries)
        XCTAssertTrue(swipeBack(app, until: any["world-0"]), "edge swipe goes back to the worlds list")
        Thread.sleep(forTimeInterval: 1)
        // worlds list → title
        XCTAssertTrue(swipeBack(app, until: any["title"]), "edge swipe goes back to the title")
        // the title has nothing behind it: a swipe there changes nothing
        swipeFromLeftEdge(app)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(any["title"].exists, "the title stays")
    }

    /// QUALITY 1 asks for a usable title in under a second on an iPhone 13. CI simulators aren't phones, so this is
    /// a baseline to catch regressions (the log prints the average); Dan's phone gives the real number.
    @MainActor
    func testLaunchTime() {
        let options = XCTMeasureOptions(); options.iterationCount = 3
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)], options: options) {
            let app = XCUIApplication()
            app.launchArguments = ["-fresh", "-notips"]
            app.launch()
            _ = app.descendants(matching: .any)["title"].waitForExistence(timeout: 15)
            app.terminate()
        }
    }

    @MainActor
    private func swipeBack(_ app: XCUIApplication, until target: XCUIElement) -> Bool {
        for _ in 0..<2 {
            swipeFromLeftEdge(app)
            if target.waitForExistence(timeout: 6) { return true }
        }
        return false
    }

    @MainActor
    private func swipeFromLeftEdge(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
    }
}
