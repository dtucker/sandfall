import XCTest
@testable import SandfallKit

final class SandfallKitTests: XCTestCase {
    func testLevelCountIsTheSumOfTheWorlds() {
        XCTAssertEqual(Game.levelCount, Game.sizes.reduce(0, +))
        XCTAssertEqual(Game.levels(inWorld: 0).lowerBound, 0)
        XCTAssertEqual(Game.levels(inWorld: Game.worldCount - 1).upperBound, Game.levelCount)
    }

    func testPlaceSplitsWorldAndIndex() {
        for w in 0..<Game.worldCount {
            let r = Game.levels(inWorld: w)
            XCTAssertEqual(Game.place(of: r.lowerBound).world, w)
            XCTAssertEqual(Game.place(of: r.lowerBound).index, 0)
            XCTAssertEqual(Game.place(of: r.upperBound - 1).world, w)
            XCTAssertEqual(Game.place(of: r.upperBound - 1).index, Game.size(of: w) - 1)
        }
    }

    /// Worlds of any size (Dan, 2026-12-14): numbering, roads cut to size, and a world ending on its main road.
    func testWorldsOfAnySize() {
        let saved = Game.sizes
        defer { Game.configure(sizes: saved) }
        Game.configure(sizes: [35, 12, 70])
        XCTAssertEqual(Game.levelCount, 117)
        XCTAssertEqual(Game.place(of: 35).world, 1)
        XCTAssertEqual(Game.place(of: 46).index, 11)
        XCTAssertEqual(Game.place(of: 47).world, 2)
        for w in 0..<3 {
            let r = GameProgress.route(w)
            XCTAssertEqual(r.parents.count, Game.size(of: w))
            XCTAssertTrue(r.parents.enumerated().allSatisfy { $0.element < $0.offset })
            let last = GameProgress.last(ofWorld: w)
            XCTAssertTrue(Game.levels(inWorld: w).contains(last))
            XCTAssertFalse(GameProgress.isSide(last))
        }
        var p = GameProgress([:])
        for n in Game.levels(inWorld: 0) { _ = p.recordWin(n, stars: 1) }
        XCTAssertTrue(p.isWorldDone(0))
        XCTAssertEqual(p.doneCount(inWorld: 0), 35)
    }

    /// A save from another set of levels keeps its settings and starts over (Dan, 2026-12-14).
    func testSaveFromOtherLevelsStartsOver() {
        let old: Save = ["sandfall-content": "0", "sandfall-stars": "{\"L3\":2}", "sandfall-level": "3", "sandfall-sound": "false"]
        let s = GameProgress.forCurrentContent(old)
        XCTAssertNil(s["sandfall-stars"]); XCTAssertNil(s["sandfall-level"])
        XCTAssertEqual(s["sandfall-sound"], "false")
        XCTAssertEqual(s["sandfall-content"], String(GameProgress.contentVersion))
        let same: Save = ["sandfall-content": String(GameProgress.contentVersion), "sandfall-stars": "{\"L3\":2}"]
        XCTAssertEqual(GameProgress.forCurrentContent(same), same)
    }
}
