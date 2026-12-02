import Foundation
import XCTest
import SandfallKit

/// The Swift engine replays the web version's golden fixtures and reaches exactly the same states (docs/DATA.md).
final class GoldenReplayTests: XCTestCase {
    struct Miss: CustomStringConvertible {
        let n: Int, t: Int, what: String
        var description: String { "level \(n) tick \(t): \(what)" }
    }

    static func replay(_ f: GoldenLevel, level: Level, picture: Picture, engine: EngineConstants) -> Miss? {
        let b = Board(level: level, picture: picture, engine: engine, seed: f.seed)
        let checks = Dictionary(f.hashes.map { ($0.t, $0) }, uniquingKeysWith: { _, last in last })
        var a = 0
        for t in 0...f.end {
            while a < f.actions.count && f.actions[a].t == t {
                if case .place(_, let line) = f.actions[a] { b.place(line) }
                a += 1
            }
            b.tick()
            if let c = checks[t] {
                let g = FNV.hex(b.gridHash), j = FNV.hex(b.jarHash)
                if g != c.grid || j != c.jars || b.remaining != c.remaining {
                    return Miss(n: f.n, t: t, what: "grid \(g) want \(c.grid), jars \(j) want \(c.jars), left \(b.remaining) want \(c.remaining)")
                }
            }
        }
        if b.won != f.won { return Miss(n: f.n, t: f.end, what: "won \(b.won) want \(f.won)") }
        return nil
    }

    func replayAll(_ mode: Mode, worlds: Range<Int> = 0..<Game.worldCount) throws -> (count: Int, misses: [Miss]) {
        let res = LevelDataTests.resources
        let engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        var count = 0, misses: [Miss] = []
        for w in worlds {
            let levels = Dictionary(uniqueKeysWithValues: try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.map { ($0.n, $0) })
            let pics = Dictionary(try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).filter { $0.kind == .level }.map { ($0.level, $0) },
                                  uniquingKeysWith: { a, _ in a })
            for f in try Golden.world(w, at: GoldenTests.golden).levels where f.mode == mode {
                count += 1
                if let m = Self.replay(f, level: levels[f.n]!, picture: pics[f.n]!, engine: engine) { misses.append(m) }
            }
        }
        return (count, misses)
    }

    func testMulberryMatchesJS() {
        // mulberry32(1) in the web version: 0.6270739405881613, 0.002735721180215478, 0.5274470399599522
        var r = SimRandom(seed: 1)
        XCTAssertEqual(r.next(), 0.6270739405881613)
        XCTAssertEqual(r.next(), 0.002735721180215478)
        XCTAssertEqual(r.next(), 0.5274470399599522)
    }

    func testBeltLevelsReplayExactly() throws {
        let (count, misses) = try replayAll(.belt)
        XCTAssertEqual(count, 771)
        XCTAssertTrue(misses.isEmpty, "\(misses.count) of \(count) belt levels differ; first: \(misses.prefix(10).map(\.description).joined(separator: "\n"))")
    }
}
