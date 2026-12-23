import UIKit
import XCTest

/// N12: every world's title, gallery, a level and its win card, for the 36-world review sheet
/// (tools/compare/worlds.py puts them beside the web's). Runs on one device (iPhone 16) to keep CI time down;
/// launch with SHEET_ALL=1 in the environment to shoot every device.
final class ThemeSheetTests: XCTestCase {
    /// A belt, slide or blocks level per world (picture 15 in every world).
    static let levels = (0..<WorldSizes.sizes.count).map { WorldSizes.start(of: $0) + 14 }

    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testEveryWorld() throws {
        let app = XCUIApplication()
        // the runner doesn't see CI's environment, so the device is told by the app's window (iPhone 16: 393 x 852)
        app.launchArguments = ["-fresh", "-revealAuto"]
        app.launch()
        let size = app.windows.firstMatch.frame.size
        app.terminate()
        guard size == CGSize(width: 393, height: 852) || ProcessInfo.processInfo.environment["SHEET_ALL"] == "1" else {
            throw XCTSkip("sheet runs on iPhone 16 (this is \(size))")
        }
        for w in 0..<WorldSizes.sizes.count {
            let first = WorldSizes.start(of: w)
            let order = w == 0 ? "0" : "0,\(w)"
            app.launchArguments = ["-fresh", "-order", order, "-done", "\(first)-\(first + 13)", "-revealAuto"]
            app.launch()
            let any = app.descendants(matching: .any)
            XCTAssertTrue(any["title"].waitForExistence(timeout: 15), "world \(w) title")
            Thread.sleep(forTimeInterval: 0.8)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: String(format: "w%02d-title", w), in: self)
            any["play"].tap()
            XCTAssertTrue(any["frame-\(first + 14)"].waitForExistence(timeout: 10), "world \(w) gallery")
            Thread.sleep(forTimeInterval: 1.0)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: String(format: "w%02d-gallery", w), in: self)
            app.terminate()

            app.launchArguments = ["-fresh", "-board", String(Self.levels[w]), "-still", "-win"]
            app.launch()
            XCTAssertTrue(any["board"].waitForExistence(timeout: 15), "world \(w) level")
            Thread.sleep(forTimeInterval: 1.0)
            ScreenshotTests.save(XCUIScreen.main.screenshot(), name: String(format: "w%02d-win", w), in: self)
            app.terminate()
        }
    }
}
