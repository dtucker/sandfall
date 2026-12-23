import Foundation
import XCTest
import SandfallKit

/// Dragging pieces in slide and blocks trays moves and snaps them exactly as the web version (Drags/drags.json,
/// from tools/export/drags.js).
final class TrayDragTests: XCTestCase {
    struct Fixture: Decodable {
        struct Drag: Decodable { let piece: Int; let path: [[Double]]; let blocked: [Bool]; let before: [[Double]]; let snap: [[Double]] }
        struct Case: Decodable { let n: Int; let mode: Mode; let rows: Int; let cellW: Double; let rowH: Double; let drags: [Drag] }
        let cases: [Case]
    }

    func testDragsMatchTheWebVersion() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Drags/drags.json")
        let fx = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
        let res = LevelDataTests.resources
        let engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        var misses: [String] = [], drags = 0
        for cs in fx.cases {
            let w = Game.place(of: cs.n).world
            let level = try LevelData.world(w, at: res.appendingPathComponent("Levels")).levels.first { $0.n == cs.n }!
            let pic = try PicturePack.world(w, at: res.appendingPathComponent("Pictures")).first { $0.level == cs.n && $0.kind == .level }!
            let b = Board(level: level, picture: pic, engine: engine, seed: 1)
            XCTAssertEqual(level.tray?.rows, cs.rows)
            caseLoop: for (k, d) in cs.drags.enumerated() {
                drags += 1
                let drag = TrayDrag(board: b, piece: b.startPieces[d.piece], cellW: cs.cellW, rowH: cs.rowH)
                for (i, pt) in d.path.enumerated() {
                    let blocked = drag.move(dx: pt[0], dy: pt[1])
                    if blocked != d.blocked[i] { misses.append("level \(cs.n) drag \(k) step \(i): blocked \(blocked)"); break caseLoop }
                }
                let before = b.startPieces.map { [$0.r, $0.c] }
                if before != d.before { misses.append("level \(cs.n) drag \(k): positions \(before) want \(d.before)"); break }
                drag.end()
                b.finishSnap()
                let snap = b.startPieces.map { [$0.r, $0.c] }
                if snap != d.snap { misses.append("level \(cs.n) drag \(k): snapped \(snap) want \(d.snap)"); break }
            }
        }
        XCTAssertEqual(drags, 1224)   // drags.json for the museum pictures (M8), poster worlds (N22)
        XCTAssertTrue(misses.isEmpty, "\(misses.count) cases differ; first: \(misses.prefix(5).joined(separator: "\n"))")
    }

    func testSnappedPiecesGlideAt9CellsASecond() throws {
        let res = LevelDataTests.resources
        let engine = try LevelData.engine(at: res.appendingPathComponent("Levels"))
        let level = try LevelData.world(0, at: res.appendingPathComponent("Levels")).levels.first { $0.mode == .slide }!
        let pic = try PicturePack.world(0, at: res.appendingPathComponent("Pictures")).first { $0.level == level.n && $0.kind == .level }!
        let b = Board(level: level, picture: pic, engine: engine, seed: 1)
        XCTAssertTrue(b.sandHeld)
        let p = b.pieces.first { $0.r == 1 }!
        p.r = 0.4
        let drag = TrayDrag(board: b, piece: p, cellW: 65, rowH: 65)
        drag.end()
        XCTAssertFalse(b.sandHeld)
        b.tick()
        XCTAssertEqual(p.r, 0.4 - engine.STEP * 9, accuracy: 1e-12)   // slide snaps to the nearest row, 0
        for _ in 0..<10 { b.tick() }
        XCTAssertTrue(b.snapping.isEmpty)
        XCTAssertEqual(p.r, 0)
    }
}
