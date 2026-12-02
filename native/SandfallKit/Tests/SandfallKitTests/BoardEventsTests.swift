import Foundation
import XCTest
import SandfallKit

/// The renderer's hooks: watching a game changes nothing, and every grain is accounted for exactly once
/// (drunk, swept, or still in the sand when the finish starts).
final class BoardEventsTests: XCTestCase {
    func testEventsAccountForEveryGrainAndChangeNothing() throws {
        let res = LevelDataTests.resources
        let engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        let golden = try Golden.world(0, at: GoldenTests.golden).levels
        let levels = try LevelData.world(0, at: res.appendingPathComponent("Levels")).levels
        let pics = try PicturePack.world(0, at: res.appendingPathComponent("Pictures"))
        var modes = Set<Mode>()
        for f in golden where f.won && !modes.contains(f.mode) {
            modes.insert(f.mode)
            let level = levels.first { $0.n == f.n }!, pic = pics.first { $0.level == f.n && $0.kind == .level }!
            let b = Board(level: level, picture: pic, engine: engine, seed: f.seed)
            var pulled = 0, swept = 0, leftAtFinish = -1, done = Set<Int>(), boarded = 0
            b.events.pulled = { j, g in pulled += 1; XCTAssertEqual(Int(b.sand.gc[Int(g)]), j.c) }
            b.events.swept = { _, _ in swept += 1 }
            b.events.done = { j in XCTAssertFalse(done.contains(j.index), "jar \(j.index) done twice"); done.insert(j.index) }
            b.events.boarded = { _ in boarded += 1 }
            b.events.finishing = { _, s in leftAtFinish = s.cell.filter { $0 >= 0 }.count }
            let checks = Dictionary(f.hashes.map { ($0.t, $0) }, uniquingKeysWith: { _, l in l })
            var a = 0
            for t in 0...f.end {
                while a < f.actions.count && f.actions[a].t == t {
                    switch f.actions[a] {
                    case .place(_, let line): b.place(line)
                    case .set(_, let moves): for m in moves { b.setPiece(b.startPieces[m.piece], r: m.r, c: m.c) }
                    }
                    a += 1
                }
                b.tick()
                if let c = checks[t] { XCTAssertEqual(FNV.hex(b.gridHash), c.grid, "level \(f.n) tick \(t)") }
            }
            XCTAssertTrue(b.won)
            XCTAssertEqual(pulled + swept + leftAtFinish, b.totalGrains, "level \(f.n) (\(f.mode))")
            if f.mode == .belt { XCTAssertGreaterThan(boarded, 0) }
            XCTAssertFalse(done.isEmpty)
        }
        XCTAssertEqual(modes, [.belt, .slide, .blocks])
    }
}
