import Foundation
import XCTest
import SandfallKit

/// Undo matches the web version: snapshot a third of the way into a golden replay, undo back to it two thirds in,
/// play on, and every state hash matches (Golden/undo.json from tools/export/undo.js).
final class UndoTests: XCTestCase {
    struct Step: Decodable {
        let t: Int; let place: Int?; let set: [GoldenLevel.Move]?; let undo: Bool?; let snap: Bool?
    }
    struct Case: Decodable { let n: Int; let mode: Mode; let seed: UInt32; let script: [Step]; let won: Bool; let end: Int; let hashes: [GoldenLevel.Check] }
    struct File: Decodable { let levels: [Case] }

    func testUndoReplaysMatchTheWebVersion() throws {
        let fx = try JSONDecoder().decode(File.self, from: Data(contentsOf: GoldenTests.golden.appendingPathComponent("undo.json")))
        let res = LevelDataTests.resources, engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        var misses: [String] = []
        for f in fx.levels {
            let w = Game.place(of: f.n).world
            let level = try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.first { $0.n == f.n }!
            let pic = try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).first { $0.level == f.n && $0.kind == .level }!
            let b = Board(level: level, picture: pic, engine: engine, seed: f.seed)
            let checks = Dictionary(f.hashes.map { ($0.t, $0) }, uniquingKeysWith: { _, l in l })
            var a = 0, snap: Board.Snapshot?
            levelLoop: for t in 0...f.end {
                while a < f.script.count && f.script[a].t == t {
                    let e = f.script[a]; a += 1
                    if e.snap == true { snap = b.snapshot() }
                    if e.undo == true { b.restore(snap!) }
                    else if let q = e.place { b.place(q) }
                    else if let ms = e.set { for m in ms { if let p = b.piece(startIndex: m.piece) { b.setPiece(p, r: m.r, c: m.c) } else { b.releaseSand() } } }
                }
                b.tick()
                if let c = checks[t] {
                    let g = FNV.hex(b.gridHash), j = FNV.hex(b.jarHash)
                    if g != c.grid || j != c.jars || b.remaining != c.remaining {
                        misses.append("level \(f.n) tick \(t): grid \(g)/\(c.grid) jars \(j)/\(c.jars) left \(b.remaining)/\(c.remaining)"); break levelLoop
                    }
                }
            }
        }
        XCTAssertEqual(fx.levels.count, 134)   // N23: 1,867 levels
        XCTAssertTrue(misses.isEmpty, "\(misses.count) differ; first: \(misses.prefix(5).joined(separator: "\n"))")
    }

    func testPlaceAndUndoRoundTrip() throws {
        let res = LevelDataTests.resources, engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        let level = try LevelData.world(0, at: res.appendingPathComponent("Levels")).levels.first { $0.mode == .belt }!
        let pic = try PicturePack.world(0, at: res.appendingPathComponent("Pictures")).first { $0.level == level.n && $0.kind == .level }!
        let b = Board(level: level, picture: pic, engine: engine, seed: 7)
        let start = (b.gridHash, b.jarHash)
        XCTAssertFalse(b.undo())
        XCTAssertTrue(b.place(0))
        for _ in 0..<300 { b.tick() }
        XCTAssertNotEqual(b.jarHash, start.1)
        XCTAssertEqual(b.jarsUsed, 1)
        XCTAssertTrue(b.undo())
        XCTAssertEqual(b.gridHash, start.0)
        XCTAssertEqual(b.jarHash, start.1)
        XCTAssertEqual(b.jarsUsed, 0)
        XCTAssertEqual(b.remaining, b.totalGrains)
        // the history keeps the last 200
        for _ in 0..<205 { _ = b.place(0); b.undo(); b.place(0) ; b.restore(b.snapshot()) }
        XCTAssertLessThanOrEqual(b.history.count, Board.historyLimit)
    }
}
