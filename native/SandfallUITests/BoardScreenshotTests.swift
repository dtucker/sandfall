import XCTest

/// N6: the board of 21 sample levels (belt, slide, blocks; light and dark worlds; early to late), for side-by-side
/// review against the web version (tools/export/board.js --shots, tools/compare/sheet.py). Keep SAMPLES in step
/// with tools/export/board.js.
final class BoardScreenshotTests: XCTestCase {
    static let SAMPLES = [0, 1, 2, 69, 159, 250, 275, 365, 548, 552, 595, 806, 916, 940, 1102, 1144, 1144, 1419, 1604, 1608, 1647]

    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testSampleBoards() {
        for n in Self.SAMPLES {
            let app = XCUIApplication()
            app.launchArguments = ["-board", String(n), "-still"]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15), "level \(n)")
            Thread.sleep(forTimeInterval: 0.6)  // let Metal present its first frame
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "board-\(n)", in: self)
            app.terminate()
        }
    }
}

/// N7b: the tilt board (light and dark worlds) at the start, and in play.
final class BonusScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testBonusBoards() {
        for n in [12, 60] {
            let app = XCUIApplication()
            app.launchArguments = ["-board", String(n), "-still"]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15), "level \(n)")
            Thread.sleep(forTimeInterval: 0.6)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "bonus-\(n)", in: self)
            app.terminate()
        }
        for n in [12] {
            let app = XCUIApplication()
            app.launchArguments = ["-board", String(n), "-autoplay", "-overlay", "-revealAuto"]
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["board"].waitForExistence(timeout: 15), "level \(n)")
            for k in 1...2 {
                Thread.sleep(forTimeInterval: 5)
                ScreenshotTests.save(XCUIScreen.main.screenshot(), name: "bonusplay-\(n)-\(k)", in: self)
            }
            app.terminate()
        }
    }
}
