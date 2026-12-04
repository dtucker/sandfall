import XCTest

/// N16b: Apple's review prompt on a win card once enough pictures are finished, once per version; Settings'
/// Feedback rows (Send feedback, Rate Sandfall), shown here with stand-in values since the real ones aren't set yet.
/// The prompt is drawn by iOS outside the app (springboard), and can take several seconds on CI.
final class FeedbackTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testRatingAskWaitsForEightPictures() {
        let app = XCUIApplication()
        // 7 finished: a win card, and no prompt
        app.launchArguments = ["-fresh", "-ratingTest", "-done", "0-6", "-board", "14", "-still", "-win"]
        app.launch()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 20), "win card")
        Thread.sleep(forTimeInterval: 8)
        XCTAssertFalse(notNow(app).exists, "no prompt before 8 pictures")
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "rating-not-yet", in: self)
        app.terminate()

        // 8 finished: the prompt comes up a moment after the card
        app.launchArguments = ["-fresh", "-ratingTest", "-done", "0-7", "-board", "14", "-still", "-win"]
        app.launch()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 20), "win card")
        // iOS draws the prompt out of process, and slowly on a busy simulator (seen at 5+ s on the SE)
        let button = notNow(app)
        let shown = button.waitForExistence(timeout: 20)
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "rating-ask", in: self)
        XCTAssertTrue(shown, "rating prompt at 8 pictures")
        if shown {
            button.tap()
            XCTAssertTrue(button.waitForNonExistence(timeout: 10), "prompt dismissed")
        }

        // the same version again (Replay brings the card back): no second ask
        app.buttons["Replay"].tap()
        XCTAssertTrue(app.buttons["Next level"].waitForExistence(timeout: 20), "win card again")
        Thread.sleep(forTimeInterval: 8)
        XCTAssertFalse(notNow(app).exists, "asked once per version")
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "rating-once", in: self)
    }

    @MainActor
    func testFeedbackRows() {
        let app = XCUIApplication()
        // without the address and App Store ID, Settings has no Feedback section
        app.launchArguments = ["-fresh", "-done", "0-13"]
        app.launch()
        let any = app.descendants(matching: .any)
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        any["play"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        XCTAssertTrue(any["setting-sound"].waitForExistence(timeout: 10), "settings form")
        XCTAssertFalse(any["setting-feedback"].exists, "no feedback row without an address")
        app.terminate()

        app.launchArguments = ["-fresh", "-done", "0-13", "-supportEmail", "hello@example.com", "-appStoreID", "1234567890"]
        app.launch()
        XCTAssertTrue(any["title"].waitForExistence(timeout: 15))
        any["play"].tap()
        XCTAssertTrue(any["frame-14"].waitForExistence(timeout: 10))
        app.buttons["Settings"].tap()
        let feedback = any["setting-feedback"]
        // the lower rows: scroll until they're on screen
        for _ in 0..<4 where !feedback.isHittable { app.swipeUp() }
        XCTAssertTrue(feedback.waitForExistence(timeout: 10), "Send feedback row")
        XCTAssertTrue(any["setting-rate"].exists, "Rate Sandfall row")
        Thread.sleep(forTimeInterval: 0.8)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "settings-feedback", in: self)
        // the simulator has no Mail account: the mailto link opens nothing, so the address is copied instead
        feedback.tap()
        Thread.sleep(forTimeInterval: 2)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "settings-feedback-tapped", in: self)
    }

    /// The review prompt's dismiss button, wherever iOS draws it.
    @MainActor
    private func notNow(_ app: XCUIApplication) -> XCUIElement {
        let mine = app.buttons["Not Now"]
        if mine.exists { return mine }
        return XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Not Now"]
    }
}
