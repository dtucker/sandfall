import XCTest

/// N16: App Store screenshots from the native app, at full size, on the 6.9" iPhone (16 Pro Max) and the 13" iPad.
/// CI commits them to appstore/<device>/. Real screens only: no captions, no tips, a clean 9:41 status bar.
/// Skipped on the other simulators.
final class AppStoreTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testAppStoreScreenshots() throws {
        // the 6.9" iPhone is 1320 px wide, iPads more; measured from a real screenshot (the test runner's own
        // UIScreen reports a scaled-down size, and the device name doesn't reach it)
        let img = XCUIScreen.main.screenshot().image
        let px = min(img.size.width, img.size.height) * img.scale
        try XCTSkipUnless(px >= 1300, "App Store sizes only")
        // the gallery opens around the next picture: on a 3-column phone keep it near the top, so the wall starts
        // with the world's name; the iPad's 6 columns show 45 finished pictures from the top
        let done = px >= 2000 ? "0-44" : "0-14"
        let app = XCUIApplication()
        let any = app.descendants(matching: .any)
        func shot(_ name: String) { ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "appstore-\(name)", in: self) }

        // 1. the title, a player well into the first world
        app.launchArguments = ["-fresh", "-notips", "-done", done]
        app.launch()
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        Thread.sleep(forTimeInterval: 1.2)
        shot("1-title")
        // 2. the gallery: finished pictures hanging on the wall
        any["play"].tap()
        XCTAssertTrue(any["frame-3"].waitForExistence(timeout: 10) || any["frame-30"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.5)
        shot("2-gallery")
        app.terminate()

        // 3. a level mid-drain (belt), 4. a dark world mid-drain, 5. a slide level: screenshots only, no UI queries
        // while the sand runs (they time out on the big simulators)
        for (n, wait, name) in [(0, 9.0, "3-belt"), (1144, 10.0, "4-later"), (1, 8.0, "5-slide")] {
            app.launchArguments = ["-board", "\(n)", "-autoplay", "-fresh", "-notips"]
            app.launch()
            // one look, as the level opens (before the sand gets busy), that it's the level and not the gallery
            if !any["board"].waitForExistence(timeout: 10) { app.terminate(); app.launch() }
            Thread.sleep(forTimeInterval: wait)
            shot(name)
            app.terminate()
        }

        // 6. a finished picture and its card
        app.launchArguments = ["-board", "14", "-win", "-fresh", "-notips", "-done", "0-14"]
        app.launch()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 1.0)
        shot("6-win")
        app.terminate()

        // 7. the worlds found so far, each in its own art movement
        app.launchArguments = ["-fresh", "-notips", "-done", "0-51,397-467,235-270", "-order", "0,9,5"]
        app.launch()
        XCTAssertTrue(any["worlds"].waitForExistence(timeout: 15))
        any["worlds"].tap()
        XCTAssertTrue(any["world-0"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.2)
        shot("7-worlds")
        app.terminate()
    }
}
