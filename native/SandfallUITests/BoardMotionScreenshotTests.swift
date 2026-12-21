import XCTest

/// N7: boards in motion (autoplay by the golden bot), screenshotted part way through and at the finish, with the
/// debug frame-time overlay on.
final class BoardMotionScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testBoardsInMotion() {
        for n in [1144, 1, 2] {   // belt (a later world), slide, blocks
            let app = XCUIApplication()
            app.launchArguments = ["-board", String(n), "-autoplay", "-overlay", "-revealAuto"]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15), "level \(n)")
            for (k, wait) in [2.5, 4.0, 6.0].enumerated() {
                Thread.sleep(forTimeInterval: wait)
                ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "motion-\(n)-\(k + 1)", in: self)
            }
            app.terminate()
        }
    }
}
