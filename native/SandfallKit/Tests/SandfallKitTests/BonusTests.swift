import Foundation
import XCTest
import SandfallKit

/// Pour and tilt levels replay the web version's scripted fixtures exactly (Golden/bonus.json, tools/export/bonus.js).
final class BonusTests: XCTestCase {
    struct Action: Decodable {
        let t: Int
        let sel: Int?, down: Double?, move: Double?, up: Int?, poke: [Double]?, finish: Int?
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
        var misses: [String] = [], pours = 0, tilts = 0
        for f in fx.levels {
            let w = Game.place(of: f.n).world
            let level = try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.first { $0.n == f.n }!
            let pic = try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).first { $0.level == f.n && $0.kind == .bonus }!
            let checks = Dictionary(f.hashes.map { ($0.t, $0) }, uniquingKeysWith: { _, l in l })
            var a = 0
            if f.mode == .pour {
                pours += 1
                let b = PourBoard(picture: pic, engine: engine, seed: f.seed)
                for t in 0...f.end {
                    while a < f.actions.count && f.actions[a].t == t {
                        let e = f.actions[a]; a += 1
                        if let c = e.sel { b.select(c) }
                        if let x = e.down { b.down(x: x) }
                        if let x = e.move { b.move(x: x) }
                        if e.up != nil { b.up() }
                        if let p = e.poke { b.poke(from: (p[0], p[1]), to: (p[2], p[3])) }
                        if e.finish != nil { b.finish() }
                    }
                    b.step()
                    if let c = checks[t], FNV.hex(b.sand.bonusGridHash) != c.grid || FNV.hex(b.stateHash) != c.state {
                        misses.append("pour \(f.n) tick \(t): grid \(FNV.hex(b.sand.bonusGridHash))/\(c.grid) state \(FNV.hex(b.stateHash))/\(c.state)"); break
                    }
                }
                if let r = f.result, let s = r.score { XCTAssertEqual(b.result?.score ?? -1, s, accuracy: 1e-6, "pour \(f.n)"); XCTAssertEqual(b.result?.stars, r.stars) }
            } else {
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
        XCTAssertEqual(pours + tilts, 126)
        XCTAssertTrue(misses.isEmpty, "\(misses.count) differ; first: \(misses.prefix(5).joined(separator: "\n"))")
    }
}
