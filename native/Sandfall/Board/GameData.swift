import CoreText
import Foundation
import SandfallKit
import SwiftUI

/// The exported game data in the app bundle (docs/DATA.md): engine constants, levels and pictures per world, and
/// the world themes (42 since N22). Loaded lazily and kept.
@MainActor
final class GameData {
    static let shared = GameData()

    let engine: EngineConstants
    let themes: [WorldTheme]
    /// The menus' Bauhaus look before the player has finished a picture (Dan, 2026-12-16). Its `world` is
    /// `GameData.menuWorld`, past the last real world, so it never indexes level data.
    let menu: WorldTheme
    /// One past the last world (the menu theme file's `world` must match: 42 since N22's poster worlds).
    static var menuWorld: Int { Game.worldCount }
    private var worlds: [Int: WorldLevels] = [:]
    private var pictures: [Int: [Picture]] = [:]
    private let levelsDir: URL, picturesDir: URL

    private init() {
        #if DEBUG
        StallWatch.shared.mark("gamedata start")
        defer { StallWatch.shared.mark("gamedata done") }
        #endif
        let res = Bundle.main.resourceURL!
        levelsDir = res.appendingPathComponent("Levels"); picturesDir = res.appendingPathComponent("Pictures")
        engine = try! LevelData.engine(at: levelsDir)
        let file = try! JSONDecoder().decode(ThemeFile.self, from: Data(contentsOf: res.appendingPathComponent("Themes/themes.json")))
        themes = file.worlds.map(WorldTheme.init)
        let menuFile = try! JSONDecoder().decode(MenuThemeFile.self, from: Data(contentsOf: res.appendingPathComponent("Themes/menu-bauhaus.json")))
        menu = WorldTheme(menuFile.theme)
        // launch speed (N17): only the faces the first screen can show (the last world played) are registered before
        // the first frame; the other ~100 files load on a background thread a moment later
        let saved = SaveStore.shared.progress
        let w = Game.place(of: saved.level).world
        let first = saved.collected.pictures > 0 ? file.worlds[w] : menuFile.theme
        Fonts.register(file.fonts, in: res.appendingPathComponent("Fonts"),
                       first: Fonts.families(in: [String(describing: first.tokens), String(describing: first.cv),
                                                  WorldStyles.familiesText(world: first.world)], of: file.fonts))
    }

    func level(_ n: Int) -> Level {
        let w = Game.place(of: n).world
        if worlds[w] == nil {
            worlds[w] = try! LevelData.world(w, at: levelsDir)
            #if DEBUG
            StallWatch.shared.mark("levels of world \(w) loaded")
            #endif
        }
        return worlds[w]!.levels.first { $0.n == n }!
    }

    func picture(_ n: Int) -> Picture {
        let w = Game.place(of: n).world
        if pictures[w] == nil { pictures[w] = try! PicturePack.world(w, at: picturesDir) }
        return pictures[w]!.first { $0.level == n && $0.kind == .level }!
    }
    /// A level's picture of a kind (a bonus level's scene is `.bonus`), if the pack has one.
    func picture(_ n: Int, kind: Picture.Kind) -> Picture? {
        let w = Game.place(of: n).world
        if pictures[w] == nil { pictures[w] = try! PicturePack.world(w, at: picturesDir) }
        return pictures[w]!.first { $0.level == n && $0.kind == kind }
    }
    func bonusPicture(_ n: Int) -> Picture? { picture(n, kind: .bonus) }

    func theme(level n: Int) -> WorldTheme { themes[Game.place(of: n).world] }
}

// ---- themes.json ----

/// `Themes/menu-bauhaus.json`: the approved Bauhaus look, restored unchanged for the menus.
struct MenuThemeFile: Decodable {
    let theme: ThemeFile.World
    let styles: WorldStyles.World
}

struct ThemeFile: Decodable {
    struct Font: Decodable { let family: String, weight: Int, style: String, file: String, postscript: String }
    struct World: Decodable {
        let world: Int, name: String, theme: String, movement: String, years: String?, dark: Bool
        let tokens: [String: String]
        let cv: [String: CVValue]
    }
    let fonts: [Font]
    let worlds: [World]
}

/// A `cv` entry: a CSS colour, an [r, g, b] triple, a list of triples, or a number.
enum CVValue: Decodable {
    case text(String), rgb([Double]), rgbs([[Double]]), number(Double)
    init(from d: Decoder) throws {
        let c = try d.singleValueContainer()
        if let s = try? c.decode(String.self) { self = .text(s) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let a = try? c.decode([Double].self) { self = .rgb(a) }
        else { self = .rgbs(try c.decode([[Double]].self)) }
    }
}

/// An sRGB colour with alpha, 0...1, that converts to SwiftUI and to Metal.
struct RGBA: Equatable {
    var r: Double, g: Double, b: Double, a: Double = 1
    init(r: Double, g: Double, b: Double, a: Double = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
    init(hex: UInt32) { r = Double(hex >> 16 & 255) / 255; g = Double(hex >> 8 & 255) / 255; b = Double(hex & 255) / 255 }
    /// '#rgb', '#rrggbb', 'rgb(r,g,b)' or 'rgba(r,g,b,a)'.
    init?(css s: String) {
        let t = s.trimmingCharacters(in: .whitespaces).lowercased()
        if t.hasPrefix("#") {
            var h = String(t.dropFirst())
            if h.count == 3 { h = h.map { "\($0)\($0)" }.joined() }
            guard h.count == 6, let v = UInt32(h, radix: 16) else { return nil }
            self.init(hex: v); return
        }
        guard let o = t.firstIndex(of: "("), let e = t.lastIndex(of: ")") else { return nil }
        let p = t[t.index(after: o)..<e].split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard p.count >= 3 else { return nil }
        self.init(r: p[0] / 255, g: p[1] / 255, b: p[2] / 255, a: p.count > 3 ? p[3] : 1)
    }
    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }
    func opacity(_ o: Double) -> RGBA { RGBA(r: r, g: g, b: b, a: a * o) }
    /// The web's `mixHex(self, other, t)`: per channel, rounded to whole 0...255 steps.
    func mixed(with o: RGBA, _ t: Double) -> RGBA {
        let m = { (a: Double, b: Double) -> Double in
            let x: Double = a * 255 + (b * 255 - a * 255) * t
            return x.rounded(.toNearestOrAwayFromZero) / 255
        }
        return RGBA(r: m(r, o.r), g: m(g, o.g), b: m(b, o.b))
    }
    var rgba8: (UInt8, UInt8, UInt8, UInt8) {
        (UInt8((r * 255).rounded()), UInt8((g * 255).rounded()), UInt8((b * 255).rounded()), UInt8((a * 255).rounded()))
    }
}

/// One world's look on the board: the web's `CV` (with the shared jar and tray colours, `POT_UI`, already merged in
/// by the exporter) and the page tokens.
struct WorldTheme {
    let world: Int, name: String, id: String, dark: Bool
    /// The art movement and its years ("Bauhaus", "1919–1933").
    let movement: String, years: String
    let tokens: [String: String]
    private let cv: [String: CVValue]

    init(_ w: ThemeFile.World) {
        world = w.world; name = w.name; id = w.theme; dark = w.dark; tokens = w.tokens; cv = w.cv
        movement = w.movement; years = w.years ?? ""
    }

    func cv(_ k: String) -> RGBA {
        switch cv[k] {
        case .text(let s): return RGBA(css: s) ?? RGBA(hex: 0xff00ff)
        case .rgb(let a): return RGBA(r: a[0] / 255, g: a[1] / 255, b: a[2] / 255)
        default: return RGBA(hex: 0xff00ff)
        }
    }
    func token(_ k: String) -> RGBA { RGBA(css: tokens[k] ?? "") ?? RGBA(hex: 0xff00ff) }

    var page: RGBA { token("bg") }
    /// First family in the theme's body font stack, e.g. 'Jost' from "'Jost',system-ui,sans-serif".
    var bodyFamily: String? {
        guard let s = tokens["body"], let q = s.firstIndex(where: { $0 == "'" || $0 == "\"" }) else { return nil }
        let rest = s[s.index(after: q)...]
        guard let e = rest.firstIndex(where: { $0 == "'" || $0 == "\"" }) else { return nil }
        return String(rest[..<e])
    }
    /// The body font at a CSS weight and size (`600 12px var(--body)`), falling back to the system font.
    func body(weight: Int, size: Double) -> Font {
        if let fam = bodyFamily, let ps = Fonts.postscript(family: fam, weight: weight) { return .custom(ps, fixedSize: size) }
        return .system(size: size, weight: weight >= 600 ? .semibold : .regular)
    }
}

/// The theme fonts bundled in Resources/Fonts, registered for this process at launch.
enum Fonts {
    nonisolated(unsafe) private static var faces: [ThemeFile.Font] = []

    /// Registers `first` families now, the rest in the background (one batch call).
    static func register(_ list: [ThemeFile.Font], in dir: URL, first: Set<String>) {
        faces = list
        for f in list where first.contains(f.family) {
            var err: Unmanaged<CFError>?
            _ = CTFontManagerRegisterFontsForURL(dir.appendingPathComponent(f.file) as CFURL, .process, &err)
        }
        let rest = list.filter { !first.contains($0.family) }.map { dir.appendingPathComponent($0.file) as NSURL }
        guard !rest.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            #if DEBUG
            StallWatch.shared.mark("fonts bg start (\(rest.count))")
            #endif
            CTFontManagerRegisterFontURLs(rest as CFArray, .process, true, nil)
            #if DEBUG
            StallWatch.shared.mark("fonts bg done")
            #endif
        }
    }

    /// The families named anywhere in these bits of theme data (plus the app's own UI faces, Jost).
    static func families(in texts: [String], of list: [ThemeFile.Font]) -> Set<String> {
        var out: Set<String> = ["Jost", "EB Garamond", "Archivo"]   // + the museum plaque's faces (N20)
        for f in Set(list.map(\.family)) where texts.contains(where: { $0.contains(f) }) { out.insert(f) }
        return out
    }
    /// The face of a family nearest to a weight (upright faces first), as a browser would pick it.
    static func postscript(family: String, weight: Int) -> String? {
        let c = faces.filter { $0.family == family }
        let pool = c.filter { $0.style == "normal" }.isEmpty ? c : c.filter { $0.style == "normal" }
        return pool.min { abs($0.weight - weight) < abs($1.weight - weight) }?.postscript
    }
    /// The italic face of a family nearest to a weight, if the family has one.
    static func italicPostscript(family: String, weight: Int) -> String? {
        faces.filter { $0.family == family && $0.style == "italic" }.min { abs($0.weight - weight) < abs($1.weight - weight) }?.postscript
    }
}
