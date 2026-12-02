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

/// The board's data side: themes decode for every world, colours parse like the web's, and a scene paints its sand.
@MainActor
final class BoardSceneTests: XCTestCase {
    func testEveryWorldHasABoardTheme() {
        let t = GameData.shared.themes
        XCTAssertEqual(t.count, Game.worldCount)
        for w in t {
            for k in ["well", "wellLine", "ink", "frame", "jar", "card", "tone", "belt", "tread", "roller", "stone", "stoneMark", "text", "wall", "yellow"] {
                XCTAssertNotEqual(w.cv(k), RGBA(hex: 0xff00ff), "world \(w.world) \(k)")
            }
            XCTAssertNotEqual(w.page, RGBA(hex: 0xff00ff), "world \(w.world) page")
        }
    }

    func testCSSColours() {
        XCTAssertEqual(RGBA(css: "#fff"), RGBA(hex: 0xffffff))
        XCTAssertEqual(RGBA(css: "rgba(21,21,21,.18)")?.a, 0.18)
        // tintOf('#f7f5f0' mixed 20% towards '#d6392b') as the web rounds it
        XCTAssertEqual(RGBA(hex: 0xf7f5f0).mixed(with: RGBA(hex: 0xd6392b), 0.2).rgba8.0, 240)
    }

    func testSceneSandMatchesTheStartGrid() {
        let s = BoardScene(level: 0)
        let opaque = stride(from: 3, to: s.pixels.count, by: 4).filter { s.pixels[$0] == 255 }.count
        let walls = s.board.sand.wall.filter { $0 }.count
        XCTAssertEqual(opaque, s.board.totalGrains + walls)
    }
}
