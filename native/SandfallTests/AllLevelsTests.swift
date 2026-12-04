import SandfallKit
import SwiftUI
import XCTest
@testable import Sandfall

/// N17 (QUALITY 5, "no crash in an automated run of 300 levels"): every one of the 2,556 levels is built, laid out
/// at phone and iPad sizes, run for a moment and its board drawn, headless. The engine replays (engine.yml) prove the
/// rules; this proves the app's own code (scenes, layouts, chrome drawing, bonus boards) on every level, not just
/// the 21 samples the screenshots use. A crash here fails the run with the level's number in the log.
@MainActor
final class AllLevelsTests: XCTestCase {
    /// Phone (iPhone 16 board room) and iPad 13" portrait.
    private let sizes: [(w: Double, h: Double)] = [(393, 697), (1032, 1240)]

    /// Seven minutes a run and the same on every simulator (sizes are given above, not taken from the screen), so
    /// it runs on the iPhone 16 only.
    override func setUpWithError() throws {
        let model = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        try XCTSkipUnless(model == "iPhone 16" || model.isEmpty, "all-levels run happens on the iPhone 16 simulator")
    }

    func testEveryMainLevelBuildsAndDraws() {
        var drawn = 0
        for n in 0..<Game.levelCount {
            let mode = GameData.shared.level(n).mode
            guard mode != .pour && mode != .tilt else { continue }
            print("level \(n)")   // the last line before a crash names the level
            for (i, s) in sizes.enumerated() {
                let m = BoardMotion(scene: BoardScene(level: n), autoplay: false)
                let L = m.scene.layout(width: s.w, height: s.h)
                m.use(L)
                XCTAssertGreaterThan(L.P, 0, "level \(n): picture has a size")
                // a quarter second of play: the sand starts (belt) or stays held (trays)
                for _ in 0..<30 { m.frame(dt: 1.0 / 120) }
                // draw the chrome once per level (phone size), both layers
                if i == 0 { drawn += render(width: s.w, height: s.h) { g in
                    let c = BoardChrome(scene: m.scene, L: L, motion: m)
                    c.under(&g); c.over(&g)
                } }
            }
        }
        XCTAssertGreaterThan(drawn, 2000, "main levels drawn")
    }

    func testEveryBonusLevelBuildsAndDraws() {
        var drawn = 0
        for n in 0..<Game.levelCount {
            let mode = GameData.shared.level(n).mode
            guard mode == .pour || mode == .tilt else { continue }
            print("bonus level \(n)")
            for (i, s) in sizes.enumerated() {
                let m = BonusMotion(level: n, autoplay: false)
                let L = BonusLayout(tilt: m.isTilt, availW: s.w - 32, availH: s.h - 120)
                m.side = L.P
                for _ in 0..<30 { m.frame(dt: 1.0 / 120) }
                if i == 0 { drawn += render(width: s.w, height: s.h) { g in BonusChrome(m: m, L: L).draw(&g) } }
            }
        }
        XCTAssertGreaterThan(drawn, 300, "bonus levels drawn")
    }

    /// Draws into a small offscreen image (scale 1 keeps it quick); 1 when it produced an image.
    private func render(width: Double, height: Double, _ draw: @escaping (inout GraphicsContext) -> Void) -> Int {
        let r = ImageRenderer(content: Canvas { g, _ in draw(&g) }.frame(width: width, height: height))
        r.scale = 1
        return r.cgImage == nil ? 0 : 1
    }
}
