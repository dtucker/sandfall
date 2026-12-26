import XCTest
@testable import SandfallKit

/// N24: the guided start, then a choice of three after every painting; the favourite room.
final class ChoicesTests: XCTestCase {
    func testGuidedStartThenAChoice() {
        var p = GameProgress([:])
        XCTAssertEqual(p.picks(), [0], "a new player starts on the first painting")
        XCTAssertTrue(p.canPlay(0))
        XCTAssertFalse(p.canPlay(1))
        for n in GameProgress.guided.dropLast() {
            p.recordWin(n, stars: 2)
            XCTAssertEqual(p.guidedNext, GameProgress.guided[GameProgress.guided.firstIndex(of: n)! + 1])
        }
        p.recordWin(GameProgress.guided.last!, stars: 3)
        p.setLevel(GameProgress.guided.last!)
        XCTAssertNil(p.guidedNext, "the guided start is over")
        let c = p.picks()
        XCTAssertEqual(c.count, 3)
        XCTAssertEqual(Set(c.map { Game.place(of: $0).world }).count, 3, "three different rooms")
        XCTAssertTrue(c.allSatisfy { p.roomNext(Game.place(of: $0).world) == $0 }, "each room's next painting")
        XCTAssertFalse(c.contains { Game.place(of: $0).world == 0 }, "not the room just played (others are left)")
        XCTAssertEqual(c, c.sorted { GameProgress.hardness($0) < GameProgress.hardness($1) }, "gentlest first")
        XCTAssertTrue(c.allSatisfy(p.canPlay))
        var again = GameProgress(p.save)
        XCTAssertEqual(again.picks(), c, "the same choice after a relaunch")
    }

    func testANewChoiceAfterEveryPainting() {
        var p = Self.pastGuided()
        let c = p.picks()
        p.recordWin(c[1], stars: 2); p.setLevel(c[1])
        p.deal(after: c[1], random: { _ in 0 })
        let d = p.picks()
        XCTAssertFalse(d.contains(c[1]))
        XCTAssertFalse(d.contains { Game.place(of: $0).world == Game.place(of: c[1]).world }, "not the same room twice running")
    }

    /// One from each third of every room's next painting, lined up gentlest to trickiest (Dan, 2026-12-25).
    func testOneFromEachThird() {
        var p = Self.pastGuided()
        let rooms = p.openRooms.filter { $0 != 0 }
        let line = rooms.compactMap(p.roomNext).sorted { GameProgress.hardness($0) < GameProgress.hardness($1) }
        for r in [0, 5, 13] {
            let c = p.deal(after: GameProgress.guided.last!, random: { min(r, $0 - 1) })
            for (t, n) in c.enumerated() {
                let i = line.firstIndex(of: n)!
                XCTAssertTrue((t * line.count / 3..<(t + 1) * line.count / 3).contains(i), "pick \(t) from third \(t)")
            }
        }
    }

    func testTheFavouriteRoomIsAlwaysOnOffer() {
        var p = Self.pastGuided()
        let fav = Game.worldCount - 1
        p.setFavorite(fav)
        XCTAssertEqual(p.favorite, fav)
        XCTAssertTrue(p.picks().contains(p.roomNext(fav)!), "hearting deals it in at once")
        for _ in 0..<4 {
            let n = p.roomNext(fav)!
            p.recordWin(n, stars: 2); p.setLevel(n)
            p.deal(after: n)
            XCTAssertTrue(p.picks().contains(p.roomNext(fav)!), "even right after playing it")
        }
        let before = p.picks()
        p.setFavorite(nil)
        XCTAssertNil(p.favorite)
        XCTAssertEqual(p.picks(), before, "un-hearting keeps the choice")
        XCTAssertNil(GameProgress.erased(p.save)["sandfall-favRoom"], "erasing progress forgets it")
    }

    func testAnOldSaveIsPastTheGuidedStart() {
        var p = GameProgress([:])
        for n in 20..<45 { p.recordWin(n, stars: 1) }
        XCTAssertNil(p.guidedNext)
        XCTAssertEqual(p.picks().count, 3)
    }

    func testRoomsRampOnTheirOwn() {
        // a room's first paintings are gentle wherever the room is (N24: difficulty doesn't grow with the world number)
        for w in 1..<Game.worldCount {
            XCTAssertLessThanOrEqual(Game.difficulty[Game.start(of: w)], 3, "room \(w + 1) starts gently")
        }
    }

    static func pastGuided() -> GameProgress {
        var p = GameProgress([:])
        for n in GameProgress.guided { p.recordWin(n, stars: 2) }
        p.setLevel(GameProgress.guided.last!)
        return p
    }
}
