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
                switch f.actions[a] {
                case .place(_, let line): b.place(line)
                case .set(_, let moves): for m in moves { b.setPiece(b.startPieces[m.piece], r: m.r, c: m.c) }
                }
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

    // Split by worlds so `swift test --parallel` spreads them over the CI machine's cores.
    func check(_ mode: Mode, _ worlds: Range<Int>) throws {
        let (count, misses) = try replayAll(mode, worlds: worlds)
        XCTAssertEqual(count, Self.count(mode, worlds))
        XCTAssertTrue(misses.isEmpty, "\(misses.count) of \(count) \(mode) levels differ; first: \(misses.prefix(10).map(\.description).joined(separator: "\n"))")
    }
    func testBeltWorlds01to09() throws { try check(.belt, 0..<9) }
    func testBeltWorlds10to18() throws { try check(.belt, 9..<18) }
    func testBeltWorlds19to27() throws { try check(.belt, 18..<27) }
    func testBeltWorlds28to36() throws { try check(.belt, 27..<36) }
    func testBeltWorlds37to42() throws { try check(.belt, 36..<42) }   // N22: the poster worlds
    func testSlideWorlds01to09() throws { try check(.slide, 0..<9) }
    func testSlideWorlds10to18() throws { try check(.slide, 9..<18) }
    func testSlideWorlds19to27() throws { try check(.slide, 18..<27) }
    func testSlideWorlds28to36() throws { try check(.slide, 27..<36) }
    func testSlideWorlds37to42() throws { try check(.slide, 36..<42) }   // N22: the poster worlds
    func testBlocksWorlds01to09() throws { try check(.blocks, 0..<9) }
    func testBlocksWorlds10to18() throws { try check(.blocks, 9..<18) }
    func testBlocksWorlds19to27() throws { try check(.blocks, 18..<27) }
    func testBlocksWorlds28to36() throws { try check(.blocks, 27..<36) }
    func testBlocksWorlds37to42() throws { try check(.blocks, 36..<42) }   // N22: the poster worlds

    static func count(_ mode: Mode, _ worlds: Range<Int>) -> Int {
        let dir = LevelDataTests.resources.appendingPathComponent("Levels")
        return worlds.reduce(0) { n, w in n + ((try? LevelData.world(w, at: dir).levels.filter { $0.mode == mode }.count) ?? -1) }
    }

    func testEveryPlayableLevelIsCovered() {
        XCTAssertEqual(Self.count(.belt, 0..<42), 625)   // N22: 1,887 levels
        XCTAssertEqual(Self.count(.slide, 0..<42), 681)
        XCTAssertEqual(Self.count(.blocks, 0..<42), 442)
    }
}
