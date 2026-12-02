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

/// The board in motion, without a screen: autoplay whole levels at 120 frames a second and check every grain lands
/// and the finish plays out (all jars gone, nothing in flight, the picture coming back).
@MainActor
final class BoardMotionTests: XCTestCase {
    func play(_ n: Int, seconds: Double = 400) -> BoardMotion {
        let m = BoardMotion(scene: BoardScene(level: n), autoplay: true)
        m.use(m.scene.layout(width: 393, height: 697))
        var t = 0.0
        while t < seconds && (m.reveal ?? 0) < 1.5 { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        return m
    }

    func testAutoplayFinishesEveryMode() {
        for n in [0, 1, 2] {   // belt, slide, blocks
            let m = play(n)
            XCTAssertTrue(m.board.won, "level \(n) won")
            XCTAssertNotNil(m.reveal, "level \(n) reveal")
            XCTAssertTrue(m.particles.isEmpty && m.completing.isEmpty, "level \(n) settled")
            XCTAssertTrue(m.looks.values.allSatisfy { $0.inflight == 0 }, "level \(n) nothing in flight")
        }
    }

    func testJarsFillByShapeVolume() {
        // a round flask fills its belly first: half full is well under half its height
        XCTAssertLessThan(FillTable.height("flask", 0.5), 0.5)
        XCTAssertEqual(FillTable.height("jar", 1), 1)
        XCTAssertEqual(FillTable.height("jar", 0), 0)
        for t in ["jar", "vial", "flask", "jug", "bottle"] { XCTAssertEqual(FillTable.table(t).last ?? 0, 1, accuracy: 1e-9, t) }
    }
}

/// The bonus boards: the debug scripts play a pour and a tilt level to their end without a screen.
@MainActor
final class BonusMotionTests: XCTestCase {
    func testBonusAutoplayEnds() {
        for n in [8, 26] {   // pour, tilt
            let m = BonusMotion(level: n, autoplay: true)
            var t = 0.0
            func ended() -> Bool { switch m.kind { case .pour(let b): b.done; case .tilt(let b): b.done } }
            while t < 200 && !ended() { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
            XCTAssertTrue(ended(), "level \(n) ended")
            m.repaint()
            XCTAssertEqual(m.pixels.count, 192 * 192 * 4)
        }
    }

    func testPourGuideHatchesEveryColour() {
        let m = BonusMotion(level: 8, autoplay: false)
        // nothing poured yet: every cell is opaque (headroom or guide), and the guide shows more than one colour
        XCTAssertTrue(stride(from: 3, to: m.pixels.count, by: 4).allSatisfy { m.pixels[$0] == 255 })
        var seen = Set<UInt32>()
        for i in stride(from: 0, to: m.pixels.count, by: 4 * 97) { seen.insert(UInt32(m.pixels[i]) << 16 | UInt32(m.pixels[i + 1]) << 8 | UInt32(m.pixels[i + 2])) }
        XCTAssertGreaterThan(seen.count, 5)
    }
}
