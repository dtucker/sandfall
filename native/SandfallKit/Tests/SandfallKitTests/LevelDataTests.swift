import Foundation
import XCTest
import SandfallKit

/// The exported data (native/Sandfall/Resources) decodes, and every level's starting sand, rebuilt here from its
/// picture and floor, matches the hash the web version recorded.
final class LevelDataTests: XCTestCase {
    static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sandfall/Resources")
    var levelsDir: URL { Self.resources.appendingPathComponent("Levels") }
    var picturesDir: URL { Self.resources.appendingPathComponent("Pictures") }

    func testEngineConstants() throws {
        let e = try LevelData.engine(at: levelsDir)
        XCTAssertEqual(e.GW, Game.pictureSize)
        XCTAssertEqual(e.sizes ?? [], Game.sizes)
        XCTAssertEqual(e.perWorld, Game.maxWorldSize)
        XCTAssertEqual(e.levelCount, Game.levelCount)
        XCTAssertEqual(e.worlds.count, Game.worldCount)
        XCTAssertEqual(e.floor.tray.count, e.GW)
        XCTAssertEqual(e.types["jug"]?.necks, [-0.25, 0.25])
    }

    func testEveryLevelDecodesAndStartsAsTheWebVersion() throws {
        let e = try LevelData.engine(at: levelsDir)
        var modes: [Mode: Int] = [:], checked = 0
        for w in 0..<Game.worldCount {
            let world = try LevelData.world(w, at: levelsDir)
            XCTAssertEqual(world.levels.count, Game.size(of: w))
            let pics = try PicturePack.world(w, at: picturesDir)
            let byLevel = Dictionary(pics.filter { $0.kind == .level }.map { ($0.level, $0) }, uniquingKeysWith: { a, _ in a })
            for lv in world.levels {
                modes[lv.mode, default: 0] += 1
                XCTAssertEqual(Game.place(of: lv.n).world, w)
                guard let pic = byLevel[lv.n] else { XCTFail("no picture for \(lv.n)"); continue }
                let floor = lv.mode == .slide || lv.mode == .blocks ? e.floor.tray : e.floor.belt
                let grid = StartGrid(picture: pic, floorDepth: floor, width: e.GW, height: e.GH)
                XCTAssertEqual(FNV.hex(grid.hash), lv.startHash, "level \(lv.n)")
                XCTAssertEqual(grid.sandCount, lv.grains, "level \(lv.n)")
                // each colour's jars hold exactly its sand
                if !lv.jars.isEmpty {
                    var caps: [Int: Int] = [:], sand: [Int: Int] = [:]
                    lv.jars.forEach { caps[$0.c, default: 0] += $0.cap }
                    grid.cells.forEach { if $0 < 0xF0 { sand[Int($0), default: 0] += 1 } }
                    XCTAssertEqual(caps, sand, "level \(lv.n)")
                    XCTAssertTrue(lv.jars.allSatisfy { $0.c < pic.palette.count })
                }
                if lv.mode == .tilt {
                    XCTAssertNotNil(lv.bonus)
                    XCTAssertTrue(pics.contains { $0.level == lv.n && $0.kind == .bonus }, "no bonus picture for \(lv.n)")
                }
                checked += 1
            }
        }
        XCTAssertEqual(checked, Game.levelCount)
        XCTAssertEqual(modes, [.belt: 625, .slide: 681, .blocks: 442, .tilt: 139])   // N22: 1,887 levels
    }

    func testPicturePackRejectsGarbage() {
        XCTAssertThrowsError(try PicturePack.read(Data("nope".utf8))) { XCTAssertEqual($0 as? PicturePackError, .badMagic) }
    }
}
