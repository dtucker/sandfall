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
    /// Colour patterns (Settings; switching mid-level shows at once); each colour's mark ink.
    var patterns: Bool { Settings.patterns }
    let inks: [RGBA]
    /// Reduce Motion (Settings): hints hold still, held-back pieces don't shake.
    var reduceMotion: Bool { Settings.reduceMotion }
    /// The sand as the level started, kept for the finish, when the picture comes back whole (`snapPicture`).
    private(set) var startPixels: [UInt8] = []
    /// The same, one byte a cell (`codes()`), for the keepsake video's last beat.
    private(set) var startCodes: [UInt8] = []

    init(level n: Int, data: GameData = .shared) {
        self.n = n
        let level = data.level(n), pic = data.picture(n)
        engine = data.engine
        board = Board(level: level, picture: pic, engine: engine, seed: UInt32(n + 1))
        theme = data.theme(level: n)
        base = pic.palette.map { RGBA(hex: $0) }
        shades = pic.palette.map { GrainShades.shades($0).map { RGBA(hex: $0) } }
        grainShade = GrainShades.crisp(board.sand)
        inks = shades.map { ColourPatterns.ink($0[1]) }
        pixels = [UInt8](repeating: 0, count: engine.GW * engine.GH * 4)
        paint()
        startPixels = pixels
        startCodes = codes().codes
    }

    var mode: Mode { board.level.mode }

    /// The widest a board gets. Phones never reach the web's 720; on iPad the board grows to fill the room (N15).
    nonisolated static let maxBoard = 1100.0

    func layout(width: Double, height: Double) -> BoardLayout {
        BoardLayout(level: board.level, engine: engine, availW: width, availH: height, maxW: Self.maxBoard)
    }

    /// The web's `drawSandImage` for plain sand: each grain in its colour's shade, floor cells in the theme's wall
    /// colour, empty cells clear (the well shows through). With colour patterns on, each colour's marks
    /// (`ColourPatterns.mark`) are drawn in its ink, by where the grain is.
    func paint() {
        let s = board.sand, wall = theme.cv("wall").rgba8
        let sh8 = shades.map { $0.map(\.rgba8) }
        let cb = patterns, ink8 = inks.map(\.rgba8)
        pixels.withUnsafeMutableBufferPointer { d in
            for i in 0..<(s.width * s.height) {
                let o = i * 4, id = s.cell[i]
                var c: (UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0)
                if id >= 0 {
                    let g = Int(id), gc = Int(s.gc[g])
                    c = cb && ColourPatterns.mark(gc, i % s.width, i / s.width) ? ink8[gc] : sh8[gc][Int(grainShade[g])]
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

/// Colour patterns (the web's `cbMark` / `cbInk`): with the setting on, each colour of sand carries its own texture
/// (plain, stripes one way or the other, dots, rows, columns, a grid), so colours can be matched without telling
/// them apart. x and y are in grains; the same marks are drawn in the picture, in jar sand and on lids.
enum ColourPatterns {
    static let kinds = 7
    static func mark(_ c: Int, _ x: Int, _ y: Int) -> Bool {
        switch ((c % kinds) + kinds) % kinds {
        case 1: return (x + y) % 7 < 2
        case 2: return x % 6 < 2 && y % 6 < 2
        case 3: return y % 6 < 2
        case 4: return x % 6 < 2
        case 5: return ((x - y) % 7 + 7) % 7 < 2
        case 6: return x % 7 < 1 || y % 7 < 1
        default: return false
        }
    }
    /// The mark colour: darker on light sand, lighter on dark sand.
    static func ink(_ c: RGBA) -> RGBA {
        let (r, g, b, _) = c.rgba8
        let l = (Double(r) * 0.3 + Double(g) * 0.59 + Double(b) * 0.11) / 255
        let f = { (v: UInt8) -> Int in l > 0.5 ? Int((Double(v) * 0.58).rounded()) : Int((Double(v) + (255 - Double(v)) * 0.5).rounded()) }
        return RGBA(hex: UInt32(f(r) << 16 | f(g) << 8 | f(b)))
    }
}
