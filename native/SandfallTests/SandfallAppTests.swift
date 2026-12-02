import XCTest
import SandfallKit
@testable import Sandfall

final class SandfallAppTests: XCTestCase {
    func testHomeSubtitleUsesTheKit() {
        XCTAssertTrue(HomeView.subtitle.contains("36 worlds"))
    }

    /// The exported game data ships in the app bundle as folders, and decodes there.
    func testBundleHasTheGameData() throws {
        let res = try XCTUnwrap(Bundle(for: SandfallAppTests.self).resourceURL ?? Bundle.main.resourceURL)
        let app = Bundle.main.resourceURL ?? res
        let levels = app.appendingPathComponent("Levels")
        let e = try LevelData.engine(at: levels)
        XCTAssertEqual(e.levelCount, Game.levelCount)
        XCTAssertEqual(try LevelData.world(35, at: levels).levels.count, Game.levelsPerWorld)
        XCTAssertEqual(try PicturePack.world(0, at: app.appendingPathComponent("Pictures")).filter { $0.kind == .level }.count, 71)
        XCTAssertTrue(FileManager.default.fileExists(atPath: app.appendingPathComponent("Themes/themes.json").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: app.appendingPathComponent("Fonts/fraunces-latin-800-italic.ttf").path))
    }
}
