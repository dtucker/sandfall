import SandfallKit
import UIKit

/// N14: after a win, hands the widget the finished picture and the progress (`WidgetFeed`, shared with the widget).
@MainActor
enum WidgetPublisher {
    static func snapshot(for scene: BoardScene, progress p: GameProgress = SaveStore.shared.progress) -> WidgetSnapshot {
        let n = scene.n, place = Game.place(of: n), t = scene.theme
        return WidgetSnapshot(
            level: n, world: t.name, place: "\(place.index + 1) of \(Game.size(of: place.world))",
            name: scene.board.level.name,
            worldDone: p.doneCount(inWorld: place.world), worldTotal: Game.size(of: place.world),
            pictures: p.collected.pictures, total: Game.levelCount,
            page: t.page.argb, ink: t.token("fg").argb, muted: t.token("muted").argb, accent: t.token("accent").argb,
            dark: t.dark)
    }

    /// The picture as the level started, one pixel a grain, as a PNG.
    static func png(_ scene: BoardScene) -> Data? {
        let W = scene.engine.GW, H = scene.engine.GH
        var px = scene.startPixels
        // empty cells take the well's colour, so the picture sits on its own ground
        let well = scene.theme.cv("well").rgba8
        for i in stride(from: 0, to: px.count, by: 4) where px[i + 3] == 0 {
            px[i] = well.0; px[i + 1] = well.1; px[i + 2] = well.2; px[i + 3] = 255
        }
        guard let provider = CGDataProvider(data: Data(px) as CFData),
              let cg = CGImage(width: W, height: H, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: W * 4,
                               space: CGColorSpace(name: CGColorSpace.sRGB)!,
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                               provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { return nil }
        return UIImage(cgImage: cg).pngData()
    }

    static func publish(_ scene: BoardScene) {
        guard let png = png(scene) else { return }
        WidgetFeed.save(snapshot(for: scene), png: png)
    }
}
