import Foundation
import XCTest
@testable import SandfallKit

/// GameProgress loads every save sample exactly as the web game does (Saves/saves.json, from tools/export/saves.js):
/// the same keys written by the migrations, the same open levels, finished worlds, picks owed, totals and
/// "Next level" stops. Plus the native-only parts: recording wins, the world offer, and merging two copies.
final class ProgressTests: XCTestCase {
    struct Fixture: Decodable {
        struct Route: Decodable { let parents: [Int]; let side: [Int] }
        struct Totals: Decodable { let pics: Int; let fin: Int }
        struct Sample: Decodable {
            let name: String
            let input: [String: String]
            let stored: [String: String]
            let level: Int
            let open: String
            let done: [Int]
            let picksOwed: Int
            let totals: Totals
            let next: [String: Int]
        }
        let samples: [Sample]
        let routes: [Route]
    }
    static let fixture: Fixture = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Saves/saves.json")
        return try! JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }()

    func testRoutesMatchTheWeb() {
        XCTAssertEqual(Self.fixture.routes.count, Game.worldCount)
        for (w, r) in Self.fixture.routes.enumerated() {
            XCTAssertEqual(GameProgress.routes[w].parents, r.parents, "world \(w) parents")
            XCTAssertEqual(GameProgress.routes[w].side, r.side, "world \(w) side")
        }
    }

    func testEverySampleLoadsAsTheWebLoadsIt() {
        XCTAssertGreaterThanOrEqual(Self.fixture.samples.count, 14)
        for s in Self.fixture.samples {
            let p = GameProgress(s.input)
            XCTAssertEqual(Set(p.save.keys), Set(s.stored.keys), "\(s.name): keys")
            for (k, want) in s.stored {
                let got = p.save[k]
                if let w = JSONValue.parse(want) {
                    XCTAssertEqual(JSONValue.parse(got), w, "\(s.name): \(k) = \(got ?? "nil"), web \(want)")
                } else {
                    XCTAssertEqual(got, want, "\(s.name): \(k)")
                }
            }
            XCTAssertEqual(p.level, s.level, "\(s.name): level")
            let open = String((0..<Game.levelCount).map { p.isOpen($0) ? "1" : "0" })
            if open != s.open {
                let diff = (0..<Game.levelCount).filter { Array(open.utf8)[$0] != Array(s.open.utf8)[$0] }
                XCTFail("\(s.name): open differs at \(diff.prefix(10))")
            }
            XCTAssertEqual((0..<Game.worldCount).filter(p.isWorldDone), s.done, "\(s.name): done")
            XCTAssertEqual(p.picksOwed, s.picksOwed, "\(s.name): picksOwed")
            XCTAssertEqual(p.totals.pictures, s.totals.pics, "\(s.name): pictures")
            XCTAssertEqual(p.totals.worlds, s.totals.fin, "\(s.name): worlds")
            for (n, want) in s.next { XCTAssertEqual(p.webNext(after: Int(n)!), want, "\(s.name): web next after \(n)") }
        }
    }

    func testLoadingTwiceChangesNothing() {
        for s in Self.fixture.samples {
            let once = GameProgress(s.input).save
            XCTAssertEqual(GameProgress(once).save, once, s.name)
        }
    }

    func testRecordWinKeepsTheBestAndOpensTheRoad() {
        var p = GameProgress([:])
        XCTAssertTrue(p.isOpen(0))
        XCTAssertFalse(p.isOpen(1))
        XCTAssertTrue(p.recordWin(0, stars: 2))
        XCTAssertTrue(p.isOpen(1))
        XCTAssertFalse(p.recordWin(0, stars: 1), "a worse result doesn't replace the best")
        XCTAssertTrue(p.recordWin(0, stars: 3))
        XCTAssertEqual(p.stars(of: 0), 3)
        XCTAssertEqual(JSONValue.parse(p.save["sandfall-stars"]), .object(["L0": .number(3)]))
        XCTAssertEqual(p.next(after: 0), 1)
        p.setLevel(1)
        XCTAssertEqual(GameProgress(p.save).level, 1)
        XCTAssertEqual(GameProgress(p.save).stars(of: 0), 3)
    }

    func testFinishingAWorldOffersTwoOrThreeLockedWorldsAndPickingOneOpensIt() {
        var p = GameProgress([:])
        for i in Game.levels(inWorld: 0) { p.recordWin(i, stars: 1) }
        XCTAssertEqual(p.next(after: Game.levels(inWorld: 0).last!), -1, "nothing left in the first world")
        XCTAssertEqual(p.picksOwed, 1)
        var calls = 0
        let offer = p.currentOffer(random: { k in calls += 1; return k - 1 })
        // posters early (Dan, 2026-12-22): drawn from the easier half of the locked poster worlds; this random takes
        // the last of what's left
        let posters = (1..<Game.worldCount).filter { Game.posterWorlds[$0] }
        XCTAssertGreaterThanOrEqual(posters.count, 3)
        let half = max(3, (posters.count + 1) / 2)
        let easier = posters.sorted { (Game.worldEase[$0], -$0) > (Game.worldEase[$1], -$1) }.prefix(half)
        XCTAssertEqual(offer, Array(easier.suffix(3).reversed()))
        XCTAssertTrue(offer.allSatisfy { Game.posterWorlds[$0] })
        XCTAssertEqual(p.currentOffer(random: { _ in XCTFail("the stored offer is reused"); return 0 }), offer)
        XCTAssertEqual(GameProgress(p.save).currentOfferStored, offer, "the offer survives a reload")
        p.choose(world: offer[1])
        XCTAssertEqual(p.order, [0, offer[1]])
        XCTAssertEqual(p.picksOwed, 0)
        let first = Game.start(of: offer[1])
        XCTAssertTrue(p.isOpen(first))
        XCTAssertFalse(p.isOpen(first + 1))
        XCTAssertEqual(p.next(after: Game.levels(inWorld: 0).last!), -1)
        XCTAssertEqual(p.totals.pictures, Game.size(of: 0))
        XCTAssertEqual(p.totals.worlds, 1)
        XCTAssertEqual(calls, 3)
    }

    func testAfterThreePicksOffersComeFromEveryWorld() {
        let locked = Array(4..<Game.worldCount)
        XCTAssertEqual(GameProgress.offerPool(locked, picked: 4), GameProgress.easierHalf(locked))
        let posters = locked.filter { Game.posterWorlds[$0] }
        if posters.count >= 3 { XCTAssertEqual(GameProgress.offerPool(locked, picked: 3), GameProgress.easierHalf(posters)) }
    }

    func testSeenAndSwitches() {
        var p = GameProgress(["sandfall-seen-slide": "1", "sandfall-seen": "{\"belt\":true}", "sandfall-sound": "0"])
        XCTAssertTrue(p.hasSeen("slide"))
        XCTAssertTrue(p.hasSeen("belt"))
        XCTAssertFalse(p.hasSeen("blocks"))
        p.markSeen("blocks")
        XCTAssertTrue(GameProgress(p.save).hasSeen("blocks"))
        p.forget("slide"); p.forget("belt")
        XCTAssertFalse(p.hasSeen("slide"))
        XCTAssertFalse(p.hasSeen("belt"))
        XCTAssertTrue(p.hasSeen("blocks"))
        XCTAssertFalse(p.flag("sound", default: true))
        XCTAssertTrue(p.flag("haptics", default: true))
        p.setFlag("sound", true)
        XCTAssertEqual(p.save["sandfall-sound"], "1")
    }

    func testEraseDropsProgressKeepsSettingsAndBeatsOlderCopies() {
        let before: Save = ["sandfall-sound": "0", "sandfall-stars": GameProgress.text(["L0": 3, "L1": 2]),
                            "sandfall-level": "2", "sandfall-content": String(GameProgress.contentVersion),
                            "sandfall-layout": "3", "sandfall-savedAt": "1000000"]
        let gone = GameProgress.erased(before, at: Date(timeIntervalSince1970: 2_000))
        XCTAssertNil(gone["sandfall-stars"]); XCTAssertNil(gone["sandfall-level"])
        XCTAssertEqual(gone["sandfall-sound"], "0", "settings stay")
        XCTAssertEqual(GameProgress(gone).level, 0)
        // the old copy (another device, iCloud) can't bring the pictures back, in either order
        for m in [GameProgress.merge(gone, before), GameProgress.merge(before, gone)] {
            XCTAssertNil(m["sandfall-stars"]); XCTAssertNotNil(m["sandfall-erasedAt"])
        }
        // play after the erase is kept, and an older copy still adds nothing
        var after = gone
        after["sandfall-stars"] = GameProgress.text(["L0": 1])
        after["sandfall-savedAt"] = "3000000"
        let m = GameProgress(GameProgress.merge(before, after))
        XCTAssertEqual(m.stars, ["L0": 1])
    }

    func testMergeKeepsEverythingFinishedOnEitherCopy() {
        let phone: Save = ["sandfall-stars": "{\"L0\":3,\"L1\":1}", "sandfall-order": "[0,9]", "sandfall-layout": "3",
                           "sandfall-level": "1", "sandfall-savedAt": "200", "sandfall-seen": "{\"belt\":true}"]
        let cloud: Save = ["sandfall-stars": "{\"L0\":1,\"L2\":2}", "sandfall-order": "[0,4]", "sandfall-layout": "3",
                           "sandfall-level": "2", "sandfall-savedAt": "100", "sandfall-seen-slide": "1", "sandfall-gems": "5"]
        let m = GameProgress(GameProgress.merge(cloud, phone))
        XCTAssertEqual(m.stars(of: 0), 3)
        XCTAssertEqual(m.stars(of: 1), 1)
        XCTAssertEqual(m.stars(of: 2), 2)
        XCTAssertEqual(m.order, [0, 9, 4], "the newer copy's order first")
        XCTAssertEqual(m.level, 1, "the newer copy's level")
        XCTAssertTrue(m.hasSeen("belt"))
        XCTAssertTrue(m.hasSeen("slide"))
        XCTAssertEqual(GameProgress.merge(phone, cloud), GameProgress.merge(cloud, phone), "order of arguments doesn't matter")
        // an old-layout copy is migrated before merging
        let old: Save = ["sandfall-stars": "{\"L16\":2}"]
        XCTAssertEqual(GameProgress(GameProgress.merge(old, [:])).stars(of: 72), 2, "layout 1 L16 is L72 today")
    }

    func testNextGoesInPictureOrder() {
        var p = GameProgress([:])
        for i in 0...2 { p.recordWin(i, stars: 2) }
        // picture 4 (index 3) is a side spot off picture 3: the web's road would go to picture 5 first
        XCTAssertTrue(GameProgress.isSide(3))
        XCTAssertEqual(p.webNext(after: 2), 4)
        XCTAssertEqual(p.next(after: 2), 3, "the next picture in number order")
        p.recordWin(3, stars: 1)
        XCTAssertEqual(p.next(after: 3), 4)
        // something earlier left unplayed comes up once the later ones are done
        var q = GameProgress([:])
        for i in [0, 1, 2, 4] { q.recordWin(i, stars: 1) }
        XCTAssertEqual(q.next(after: 4), 5)
        XCTAssertEqual(q.next(after: Game.levels(inWorld: 0).last!), 3, "back to the skipped picture 4")
    }

    func testParseIntIsJavaScripts() {
        XCTAssertEqual(GameProgress.parseInt("12"), 12)
        XCTAssertEqual(GameProgress.parseInt(" 7abc"), 7)
        XCTAssertEqual(GameProgress.parseInt("-3"), -3)
        XCTAssertNil(GameProgress.parseInt("abc"))
        XCTAssertNil(GameProgress.parseInt(""))
        XCTAssertNil(GameProgress.parseInt(nil))
    }
}

extension GameProgress {
    /// The offer as loaded from the save (filtered to locked worlds), without making a new one.
    var currentOfferStored: [Int] { offer }
}
