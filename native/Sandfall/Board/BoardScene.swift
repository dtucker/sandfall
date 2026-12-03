import Foundation
import SandfallKit
import SwiftUI

/// One level on screen: the engine's board plus what drawing it needs (the world's theme, each colour's four
/// shades, each grain's shade). The renderer reads it; it never changes the game.
@MainActor
final class BoardScene {
    let n: Int
    let board: Board
    let theme: WorldTheme
    let engine: EngineConstants
    /// Palette colours (the jars' and pots' colours) and their four grain shades, darkest first.
    let base: [RGBA]
    let shades: [[RGBA]]
    /// Each grain's shade (0...3) by grain id, fixed at the start (`crispGrains`).
    let grainShade: [UInt8]
    /// The level's sand as RGBA, one pixel per cell, top row first; empty cells are clear. Rebuilt by `paint()`.
    private(set) var pixels: [UInt8]
    /// The sand as the level started, kept for the finish, when the picture comes back whole (`snapPicture`).
    private(set) var startPixels: [UInt8] = []

    init(level n: Int, data: GameData = .shared) {
        self.n = n
        let level = data.level(n), pic = data.picture(n)
        engine = data.engine
        board = Board(level: level, picture: pic, engine: engine, seed: UInt32(n + 1))
        theme = data.theme(level: n)
        base = pic.palette.map { RGBA(hex: $0) }
        shades = pic.palette.map { GrainShades.shades($0).map { RGBA(hex: $0) } }
        grainShade = GrainShades.crisp(board.sand)
        pixels = [UInt8](repeating: 0, count: engine.GW * engine.GH * 4)
        paint()
        startPixels = pixels
    }

    var mode: Mode { board.level.mode }

    func layout(width: Double, height: Double) -> BoardLayout {
        BoardLayout(level: board.level, engine: engine, availW: width, availH: height)
    }

    /// The web's `drawSandImage` for plain sand: each grain in its colour's shade, floor cells in the theme's wall
    /// colour, empty cells clear (the well shows through).
    func paint() {
        let s = board.sand, wall = theme.cv("wall").rgba8
        let sh8 = shades.map { $0.map(\.rgba8) }
        pixels.withUnsafeMutableBufferPointer { d in
            for i in 0..<(s.width * s.height) {
                let o = i * 4, id = s.cell[i]
                var c: (UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0)
                if id >= 0 {
                    let g = Int(id)
                    c = sh8[Int(s.gc[g])][Int(grainShade[g])]
                } else if s.wall[i] { c = wall }
                d[o] = c.0; d[o + 1] = c.1; d[o + 2] = c.2; d[o + 3] = c.3
            }
        }
    }

    /// The picture as the level started, for sharing: 4 screen pixels per grain, crisp.
    var pictureImage: Image {
        let W = engine.GW, H = engine.GH, k = 4
        var big = [UInt8](repeating: 0, count: W * k * H * k * 4)
        for y in 0..<(H * k) { for x in 0..<(W * k) {
            let s = ((y / k) * W + x / k) * 4, d = (y * W * k + x) * 4
            big[d] = startPixels[s]; big[d + 1] = startPixels[s + 1]; big[d + 2] = startPixels[s + 2]
            big[d + 3] = startPixels[s + 3] == 0 ? 255 : startPixels[s + 3]
        } }
        let cg = CGImage(width: W * k, height: H * k, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: W * k * 4,
                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                         provider: CGDataProvider(data: Data(big) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        return Image(decorative: cg, scale: 1)
    }

    /// The jar glass: the theme's jar colour with a fifth of the jar's own colour (`tintOf(col, 0.2)`).
    func glass(_ c: Int) -> RGBA { theme.cv("jar").mixed(with: colour(c), 0.2) }
    func colour(_ c: Int) -> RGBA { c >= 0 && c < base.count ? base[c] : RGBA(hex: 0xffffff) }
    func topShade(_ c: Int) -> RGBA { c >= 0 && c < shades.count ? shades[c][3] : RGBA(hex: 0xffffff) }
}
