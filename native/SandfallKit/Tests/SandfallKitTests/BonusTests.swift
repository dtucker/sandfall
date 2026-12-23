import Foundation
import XCTest
import SandfallKit

/// Tilt levels replay the web version's scripted fixtures exactly (Golden/bonus.json, tools/export/bonus.js).
final class BonusTests: XCTestCase {
    struct Action: Decodable {
        let t: Int
        let lean: Double?, swap: Int?, sendBack: Int?
    }
    struct Check: Decodable {
        let t: Int, grid: String, state: String
        init(from d: Decoder) throws { var u = try d.unkeyedContainer(); t = try u.decode(Int.self); grid = try u.decode(String.self); state = try u.decode(String.self) }
    }
    struct Result: Decodable { let score: Double?; let stars: Int?; let secs: Int?; let broke: Bool? }
    struct Case: Decodable { let n: Int; let mode: Mode; let seed: UInt32; let actions: [Action]; let end: Int; let result: Result?; let hashes: [Check] }
    struct File: Decodable { let levels: [Case] }

    func testBonusLevelsReplayExactly() throws {
        let fx = try JSONDecoder().decode(File.self, from: Data(contentsOf: GoldenTests.golden.appendingPathComponent("bonus.json")))
        let res = LevelDataTests.resources, engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        var misses: [String] = [], tilts = 0
        for f in fx.levels {
            let w = Game.place(of: f.n).world
            let level = try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.first { $0.n == f.n }!
            let pic = try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).first { $0.level == f.n && $0.kind == .bonus }!
            let checks = Dictionary(f.hashes.map { ($0.t, $0) }, uniquingKeysWith: { _, l in l })
            var a = 0
            do {
                tilts += 1
                let b = TiltBoard(picture: pic, level: f.n, par: level.bonus!.par!, engine: engine, seed: f.seed)
                for t in 0...f.end {
                    while a < f.actions.count && f.actions[a].t == t {
                        let e = f.actions[a]; a += 1
                        if let v = e.lean { b.lean = v }
                        if let k = e.swap { b.swapIn(k) }
                        if e.sendBack != nil { b.sendBack() }
                    }
                    b.step()
                    if let c = checks[t], FNV.hex(b.sand.bonusGridHash) != c.grid || FNV.hex(b.stateHash) != c.state {
                        misses.append("tilt \(f.n) tick \(t): grid \(FNV.hex(b.sand.bonusGridHash))/\(c.grid) state \(FNV.hex(b.stateHash))/\(c.state)"); break
                    }
                }
                if let r = f.result {
                    if r.broke == true { XCTAssertTrue(b.broke, "tilt \(f.n)") }
                    else { XCTAssertEqual(b.result?.secs, r.secs, "tilt \(f.n)"); XCTAssertEqual(b.result?.stars, r.stars, "tilt \(f.n)") }
                }
            }
        }
        XCTAssertEqual(tilts, 46)   // every third tilt level (N23: 137 tilt levels)
        XCTAssertTrue(misses.isEmpty, "\(misses.count) differ; first: \(misses.prefix(5).joined(separator: "\n"))")
    }
}
