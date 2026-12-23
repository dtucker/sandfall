import XCTest
import SwiftUI
import SandfallKit
@testable import Sandfall

final class SandfallAppTests: XCTestCase {
    func testHomeSubtitleUsesTheKit() {
        XCTAssertTrue(TitleScreen.subtitle.contains("42 worlds"))
    }

    /// The exported game data ships in the app bundle as folders, and decodes there.
    func testBundleHasTheGameData() throws {
        let res = try XCTUnwrap(Bundle(for: SandfallAppTests.self).resourceURL ?? Bundle.main.resourceURL)
        let app = Bundle.main.resourceURL ?? res
        let levels = app.appendingPathComponent("Levels")
        let e = try LevelData.engine(at: levels)
        XCTAssertEqual(e.levelCount, Game.levelCount)
        XCTAssertEqual(try LevelData.world(35, at: levels).levels.count, Game.size(of: 35))
        XCTAssertEqual(try PicturePack.world(0, at: app.appendingPathComponent("Pictures")).filter { $0.kind == .level }.count, Game.size(of: 0))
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

/// The bonus board: the debug script plays a tilt level to its end without a screen.
@MainActor
final class BonusMotionTests: XCTestCase {
    func testBonusAutoplayEnds() {
        let m = BonusMotion(level: 12, autoplay: true)
        var t = 0.0
        while t < 200 && !m.isDone { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        XCTAssertTrue(m.isDone, "level 12 ended")
        m.repaint()
        XCTAssertEqual(m.pixels.count, 192 * 192 * 4)
    }
}

/// Touch on the boards, without a screen: the same calls the gesture makes, at points worked out from the layout.
@MainActor
final class TouchTests: XCTestCase {
    func testTapTheFrontOfALinePutsAJarOnTheBelt() {
        let m = BoardMotion(scene: BoardScene(level: 0))
        let L = m.scene.layout(width: 393, height: 697); m.use(L)
        let slots = m.board.slots
        for k in 0..<(slots + 1) {
            let q = k % m.board.queues.count
            m.touchDown(CGPoint(x: L.qX(q), y: L.qTop + L.jh / 2)); m.touchUp()
        }
        XCTAssertEqual(m.board.pending.count + m.board.belt.count, slots, "the belt holds \(slots)")
        XCTAssertGreaterThan(m.railFlash, 0, "one more is refused")
    }

    func testDragAJarUpTheTray() {
        let m = BoardMotion(scene: BoardScene(level: 1))
        let L = m.scene.layout(width: 393, height: 697); m.use(L)
        // find a jar with an empty space straight above it
        let b = m.board
        func at(_ r: Int, _ c: Int) -> PlayPiece? { b.pieces.first { p in p.cells.contains { Int(p.r) + $0[0] == r && Int(p.c) + $0[1] == c } } }
        var found: (PlayPiece, Int, Int)?
        for r in 1..<L.rows { for c in 0..<L.cols where found == nil { if let p = at(r, c), p.jar != nil, at(r - 1, c) == nil { found = (p, r, c) } } }
        guard let (p, r, c) = found else { return XCTFail("no jar with a space above it") }
        let start = CGPoint(x: L.picX + (Double(c) + 0.5) * L.cellW, y: L.gridTop + (Double(r) + 0.5) * L.rowH)
        m.touchDown(start)
        XCTAssertNotNil(m.drag)
        for k in 1...10 { m.touchMoved(CGPoint(x: start.x, y: start.y - L.rowH * Double(k) / 10)) }
        m.touchUp()
        for _ in 0..<120 { m.frame(dt: 1.0 / 60) }
        XCTAssertEqual(p.r, Double(r - 1), "the jar moved up a row")
        XCTAssertFalse(b.sandHeld, "the sand flows after the first move")
    }

    /// N23: hold a jar and its colour lights up in the sand; the jar stays in its line when the finger lifts.
    func testHoldAJarToFindItsColour() {
        let m = BoardMotion(scene: BoardScene(level: 0))
        let L = m.scene.layout(width: 393, height: 697); m.use(L)
        let front = m.board.queues[0][0]
        m.touching = true
        m.touchDown(CGPoint(x: L.qX(0), y: L.qTop + L.jh / 2))
        for _ in 0..<12 { m.frame(dt: 1.0 / 60) }
        XCTAssertNil(m.focus, "not yet: a tap is still a tap")
        for _ in 0..<30 { m.frame(dt: 1.0 / 60) }
        XCTAssertEqual(m.focus?.shades, m.scene.shades[front.c], "its colour is lit")
        XCTAssertGreaterThan(m.focus?.amount ?? 0, 0.5)
        m.touching = false; m.touchUp()
        XCTAssertTrue(m.board.queues[0].first === front, "a hold doesn't send the jar")
        XCTAssertEqual(m.board.pending.count + m.board.belt.count, 0)
        for _ in 0..<60 { m.frame(dt: 1.0 / 60) }
        XCTAssertNil(m.focus, "faded back")
    }

    func testTiltTouch() {
        let tilt = BonusMotion(level: 12, autoplay: false); tilt.side = 361
        tilt.touchDown(CGPoint(x: 20, y: 100))   // well left of centre: lean left
        for _ in 0..<20 { tilt.frame(dt: 1.0 / 60) }
        XCTAssertLessThan(tilt.board.v, 0); XCTAssertLessThan(tilt.board.x, 96)
        tilt.touchUp()
    }
}

@MainActor
final class LevelScreenLogicTests: XCTestCase {
    func testUndoPutsTheJarBack() {
        let m = BoardMotion(scene: BoardScene(level: 0))
        let L = m.scene.layout(width: 393, height: 697); m.use(L)
        let before = m.board.queues.map(\.count)
        m.touchDown(CGPoint(x: L.qX(0), y: L.qTop + L.jh / 2)); m.touchUp()
        for _ in 0..<30 { m.frame(dt: 1.0 / 60) }
        XCTAssertTrue(m.status.canUndo)
        m.undo()
        XCTAssertEqual(m.board.queues.map(\.count), before)
        XCTAssertTrue(m.board.belt.isEmpty && m.board.pending.isEmpty)
    }

    func testPausedBoardStandsStill() {
        let m = BoardMotion(scene: BoardScene(level: 0), autoplay: true)
        m.use(m.scene.layout(width: 393, height: 697))
        m.paused = true
        for _ in 0..<120 { m.frame(dt: 1.0 / 60) }
        XCTAssertEqual(m.board.ticks, 0)
        m.paused = false
        for _ in 0..<120 { m.frame(dt: 1.0 / 60) }
        XCTAssertGreaterThan(m.board.ticks, 100)
    }
}


/// M8: every level has its artwork and credit for the reveal.
@MainActor
final class ArtworkRevealTests: XCTestCase {
    func testEveryLevelHasItsArtwork() {
        for n in [0, 14, Game.size(of: 0) - 1, Game.size(of: 0), 1000, Game.levelCount - 1] {
            XCTAssertNotNil(ArtworkReveal.image(n), "artwork \(n) (\(ArtworkReveal.key(n)))")
            XCTAssertNotNil(ArtworkReveal.credit(n), "credit \(n)")
        }
        XCTAssertTrue(ArtworkReveal.wanted(14, still: false), "level 14 opens with its artwork")
    }

    func testTheArtworkIsDrawn() throws {
        let a = try XCTUnwrap(ArtworkReveal(level: 14)); a.begin()
        let theme = GameData.shared.theme(level: 14), now = Date().addingTimeInterval(1)
        let r = ImageRenderer(content: Canvas { g, _ in a.draw(&g, pic: CGRect(x: 0, y: 0, width: 200, height: 200), below: CGRect(x: 0, y: 200, width: 200, height: 0), theme: theme, now: now) }
            .frame(width: 200, height: 200))
        let cg = try XCTUnwrap(r.cgImage)
        let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: -100, y: -100, width: cg.width, height: cg.height))
        let alpha = ctx.data!.load(fromByteOffset: 3, as: UInt8.self)
        XCTAssertGreaterThan(alpha, 200, "the painting covers the picture a second in")
    }

    /// N20: the museum plaque comes first, then the artwork, then the sand.
    func testThePlaqueComesFirst() throws {
        let p = try XCTUnwrap(ArtworkReveal.plaque(0), "level 1 has a plaque")
        XCTAssertEqual(p.artist, "Paul Gauguin"); XCTAssertEqual(p.bio, "French, 1848–1903"); XCTAssertFalse(p.title.isEmpty); XCTAssertFalse(p.museum.isEmpty)
        XCTAssertNotNil(p.medium, "level 1's medium")
        let a = try XCTUnwrap(ArtworkReveal(level: 0)); a.begin()
        let t0 = try XCTUnwrap(a.start)
        XCTAssertEqual(a.crumbleAmount(at: t0.addingTimeInterval(60)), 0, "the painting waits for a tap, however long")
        XCTAssertEqual(a.jarIn(at: t0.addingTimeInterval(60), order: 0), 0, "jars hidden until the tap")
        XCTAssertEqual(a.nudgeAmount(at: t0.addingTimeInterval(5)), 0, "no nudge at 5 s")
        XCTAssertEqual(a.nudgeAmount(at: t0.addingTimeInterval(30)), 1, "'Swipe the sign away' after 20 s")
        let t1 = t0.addingTimeInterval(30)
        XCTAssertTrue(a.letGo(at: t1))
        XCTAssertFalse(a.letGo(at: t1.addingTimeInterval(0.2)), "it comes off once")
        XCTAssertEqual(a.nudgeAmount(at: t1.addingTimeInterval(1)), 0)
        XCTAssertGreaterThan(a.crumbleAmount(at: t1.addingTimeInterval(0.7)), 0, "the painting crumbles")
        XCTAssertEqual(a.crumbleAmount(at: t1.addingTimeInterval(ArtworkReveal.outro)), 1, "all sand by the end")
        XCTAssertEqual(a.jarIn(at: t1.addingTimeInterval(ArtworkReveal.jarsFrom - 0.05), order: 0), 0, "jars come after the plaque goes")
        XCTAssertLessThan(a.jarIn(at: t1.addingTimeInterval(1.0), order: 0), a.jarIn(at: t1.addingTimeInterval(1.2), order: 0))
        XCTAssertGreaterThan(a.jarIn(at: t1.addingTimeInterval(1.0), order: 0), a.jarIn(at: t1.addingTimeInterval(1.0), order: 5), "one after another")
        XCTAssertEqual(a.jarIn(at: t1.addingTimeInterval(ArtworkReveal.outro), order: 12), 1, "all in by the end")
        let wallet = ArtworkReveal.raw(0).map { ArtworkReveal.museum($0) } ?? ""
        XCTAssertTrue(a.spoken.contains(wallet), "VoiceOver reads the museum")
    }
}
