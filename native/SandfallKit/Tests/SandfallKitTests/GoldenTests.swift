import Foundation
import XCTest
@testable import SandfallKit

/// The golden fixtures decode and line up with the level data. (The replays themselves start in N3.)
final class GoldenTests: XCTestCase {
    static let golden = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Golden")

    func testFixturesCoverEveryPlayableLevel() throws {
        let levels = LevelDataTests.resources.appendingPathComponent("Levels")
        var count = 0
        for w in 0..<Game.worldCount {
            let g = try Golden.world(w, at: Self.golden), lv = try LevelData.world(w, at: levels)
            let byN = Dictionary(uniqueKeysWithValues: lv.levels.map { ($0.n, $0) })
            for f in g.levels {
                let level = try XCTUnwrap(byN[f.n])
                XCTAssertEqual(f.mode, level.mode)
                XCTAssertEqual(f.seed, UInt32(f.n + 1))
                XCTAssertFalse(f.hashes.isEmpty)
                XCTAssertEqual(f.actions.map(\.t), f.actions.map(\.t).sorted(), "level \(f.n): actions out of order")
                for a in f.actions {
                    switch a {
                    case .place(_, let line): XCTAssertLessThan(line, level.belt?.lines.count ?? 0)
                    case .set(_, let moves): XCTAssertTrue(moves.allSatisfy { $0.piece < (level.tray?.pieces.count ?? 0) })
                    }
                }
                count += 1
            }
            XCTAssertEqual(g.levels.count, lv.levels.filter { $0.mode != .pour && $0.mode != .tilt }.count, "world \(w + 1)")
        }
        XCTAssertEqual(count, 771 + 807 + 600)
    }
}
