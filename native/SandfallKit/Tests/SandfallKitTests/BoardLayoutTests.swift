import Foundation
import XCTest
import SandfallKit

/// The renderer's numbers match the web version: board layout at four device sizes for 21 sample levels, grain
/// shades over whole start pictures, palette shades, and the tray cues (Golden/layout.json from tools/export/board.js).
final class BoardLayoutTests: XCTestCase {
    struct Entry: Decodable { let device: String; let n: Int; let availW: Double; let availH: Double; let L: [String: Double] }
    struct File: Decodable { let samples: [Int]; let layouts: [Entry]; let shades: [String: String] }

    static func fixture() throws -> File {
        try JSONDecoder().decode(File.self, from: Data(contentsOf: GoldenTests.golden.appendingPathComponent("layout.json")))
    }
    static func level(_ n: Int) throws -> (Level, Picture, EngineConstants) {
        let res = LevelDataTests.resources, w = Game.place(of: n).world
        let engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        let level = try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.first { $0.n == n }!
        let pic = try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).first { $0.level == n && $0.kind == .level }!
        return (level, pic, engine)
    }

    func testLayoutMatchesTheWebVersion() throws {
        let fx = try Self.fixture()
        var misses: [String] = [], cache: [Int: (Level, Picture, EngineConstants)] = [:]
        for e in fx.layouts {
            if cache[e.n] == nil { cache[e.n] = try Self.level(e.n) }
            let (level, _, engine) = cache[e.n]!
            let b = BoardLayout(level: level, engine: engine, availW: e.availW, availH: e.availH)
            var mine: [String: Double] = ["W": b.W, "H": b.H, "pad": b.pad, "top": b.top, "P": b.P, "jw": b.jw, "jh": b.jh,
                                          "drainY": b.drainY, "gs": b.gs, "picX": b.picX, "picY": b.picY]
            if b.isTray { mine.merge(["gridTop": b.gridTop, "rowH": b.rowH, "cellW": b.cellW]) { $1 } }
            else { mine.merge(["slotTop": b.slotTop, "railY": b.railY, "qTop": b.qTop, "qRows": Double(b.qRows)]) { $1 } }
            for (k, v) in mine where abs(v - (e.L[k] ?? .nan)) > 1e-6 || e.L[k] == nil {
                misses.append("\(e.device) level \(e.n) \(k): \(v) vs web \(e.L[k] ?? .nan)")
            }
        }
        XCTAssertEqual(fx.layouts.count, 84)
        XCTAssert(misses.isEmpty, misses.prefix(20).joined(separator: "\n"))
    }

    func testCrispShadesMatchTheWebVersion() throws {
        let fx = try Self.fixture()
        for n in fx.samples {
            let (level, pic, engine) = try Self.level(n)
            let b = Board(level: level, picture: pic, engine: engine, seed: UInt32(n + 1))
            let sh = GrainShades.crisp(b.sand)
            var h = FNV.offset
            for id in b.sand.cell { h = FNV.add(h, id >= 0 && b.sand.gkd[Int(id)] == 0 ? sh[Int(id)] : 0xFF) }
            XCTAssertEqual(FNV.hex(h), fx.shades[String(n)], "level \(n)")
        }
    }

    func testTextureAndPaletteShades() {
        for (x, y, s) in [(0, 0, 0), (1, 0, 2), (0, 1, 2), (191, 191, 1), (100, 57, 2), (33, 180, 2), (77, 77, 2), (150, 3, 2)] {
            XCTAssertEqual(GrainShades.textureShade(x: x, y: y), UInt8(s), "(\(x), \(y))")
        }
        var c = [0, 0, 0, 0]
        for y in 0..<192 { for x in 0..<192 { c[Int(GrainShades.textureShade(x: x, y: y))] += 1 } }
        XCTAssertEqual(c, [2886, 15441, 15984, 2553])
        XCTAssertEqual(GrainShades.shades(0xd6392b), [0xb43024, 0xc93628, 0xd73f31, 0xdb5144])
        XCTAssertEqual(GrainShades.shades(0x1f4f9e), [0x1a4285, 0x1d4a95, 0x2654a1, 0x3a64aa])
        XCTAssertEqual(GrainShades.shades(0x808080), [0x6c6c6c, 0x787878, 0x848484, 0x8f8f8f])
    }

    func testTrayCuesAtTheStart() throws {
        let (level, pic, engine) = try Self.level(1)
        let b = Board(level: level, picture: pic, engine: engine, seed: 2)
        // every space of a full picture has sand over it
        for k in 0..<engine.GC { XCTAssert((0..<b.colours).contains(b.swatchColour(space: k)), "space \(k)") }
        // only top-row jars can drink
        for p in b.pieces where p.r > engine.TOUCH { XCTAssertFalse(b.isDrinking(p)) }
    }
}

final class BoardHintTests: XCTestCase {
    func testFirstLevelsPointAtAMove() throws {
        // level 0 (belt): a line whose front jar can drink; level 1 (slide): a jar to push up under its colour
        let (l0, p0, e) = try BoardLayoutTests.level(0)
        let b0 = Board(level: l0, picture: p0, engine: e, seed: 1)
        guard case .line(let q)? = b0.hint() else { return XCTFail("belt hint") }
        XCTAssert(b0.queues.indices.contains(q))
        let (l1, p1, _) = try BoardLayoutTests.level(1)
        let b1 = Board(level: l1, picture: p1, engine: e, seed: 2)
        guard case .piece(let k, let space)? = b1.hint() else { return XCTFail("tray hint") }
        let p = b1.piece(startIndex: k)!
        XCTAssertGreaterThan(p.r, 0.5, "the hinted jar isn't already at the top")
        XCTAssertEqual(b1.swatchColour(space: space), p.jar!.c, "it goes under its own colour")
    }
}
