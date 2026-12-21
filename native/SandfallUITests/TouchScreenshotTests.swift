import XCTest

/// N8: real touches on the board through the gesture: tap three belt lines, and drag a slide jar up a row.
final class TouchScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testTapAndDrag() {
        let app = XCUIApplication()
        app.launchArguments = ["-board", "0", "-noreveal"]
        app.launch()
        let board = app.descendants(matching: .any)["board"]
        XCTAssertTrue(board.waitForExistence(timeout: 15))
        for q in 0..<3 { board.coordinate(withNormalizedOffset: CGVector(dx: (Double(q) + 0.5) / 3, dy: 0.77)).tap() }
        Thread.sleep(forTimeInterval: 3)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "touch-belt", in: self)
        app.terminate()

        app.launchArguments = ["-board", "1", "-noreveal"]
        app.launch()
        XCTAssertTrue(board.waitForExistence(timeout: 15))
        // level 1 starts with a space at the top of column 4 and a jar under it
        let from = board.coordinate(withNormalizedOffset: CGVector(dx: 3.5 / 6, dy: 0.82))
        let to = board.coordinate(withNormalizedOffset: CGVector(dx: 3.5 / 6, dy: 0.70))
        from.press(forDuration: 0.1, thenDragTo: to)
        Thread.sleep(forTimeInterval: 3)
        ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "touch-slide", in: self)
        app.terminate()
    }
}
