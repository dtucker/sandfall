import SandfallKit
import SwiftUI
import UIKit

/// The world theme's type and colours for screens around the board (the web's CSS tokens: `--display`, `--label`,
/// `--h-weight`, `--h-case`, `--h-track`, `--l-weight`, `--l-track`, `--fg`, `--muted`, `--accent`).
extension WorldTheme {
    func family(_ token: String) -> String? {
        guard let s = tokens[token], let q = s.firstIndex(where: { $0 == "'" || $0 == "\"" }) else { return nil }
        let rest = s[s.index(after: q)...]
        guard let e = rest.firstIndex(where: { $0 == "'" || $0 == "\"" }) else { return nil }
        return String(rest[..<e])
    }
    private func number(_ token: String, _ d: Double) -> Double {
        Double((tokens[token] ?? "").replacingOccurrences(of: "em", with: "").trimmingCharacters(in: .whitespaces)) ?? d
    }
    /// A font from a token's family at a CSS weight, scaling with Dynamic Type relative to `style`.
    func font(_ token: String, weight w0: Int, size: Double, relativeTo style: Font.TextStyle) -> Font {
        // Bold Text: the next heavier face the family has
        let weight = A11y.bold ? min(900, w0 + 200) : w0
        if let fam = family(token), let ps = Fonts.postscript(family: fam, weight: weight) { return .custom(ps, size: size, relativeTo: style) }
        return .system(style, weight: weight >= 700 ? .bold : weight >= 600 ? .semibold : .regular)
    }
    var headingWeight: Int { Int(tokens["h-weight"] ?? "700") ?? 700 }
    var headingUppercase: Bool { tokens["h-case"] == "uppercase" }
    /// Letter spacing in points for a size, from an em token.
    func tracking(_ token: String, size: Double) -> Double { number(token, 0) * size }

    var fg: Color { token("fg").color }
    /// Quiet text; with Increase Contrast, nearly the full text colour.
    var muted: Color { A11y.contrast ? token("fg").color.opacity(0.88) : token("muted").color }
    var accent: Color { token("accent").color }
    var onAccent: Color { token("on-accent").color }
}

/// A heading in the world's display type (`h1`).
struct ThemeHeading: View {
    let text: String, theme: WorldTheme, size: Double
    var body: some View {
        Text(theme.headingUppercase ? text.uppercased() : text)
            .font(theme.font("display", weight: theme.headingWeight, size: size, relativeTo: .title))
            .tracking(theme.tracking("h-track", size: size))
            .foregroundStyle(theme.fg)
    }
}

/// A small spaced-out capitals label (`.kick`).
struct ThemeKicker: View {
    let text: String, theme: WorldTheme
    var body: some View {
        Text(text.uppercased())
            .font(theme.font("label", weight: Int(theme.tokens["l-weight"] ?? "600") ?? 600, size: 11, relativeTo: .caption))
            .tracking(theme.tracking("l-track", size: 11))
            .foregroundStyle(theme.muted)
    }
}

extension WorldTheme {
    /// The first length in a CSS radius token ("16px 10px 18px 8px" → 16; "999px" → a capsule).
    func radius(_ token: String, _ d: Double = 0) -> Double {
        guard let first = tokens[token]?.split(separator: " ").first else { return d }
        return Double(first.replacingOccurrences(of: "px", with: "")) ?? d
    }
    var surface: Color { token("surface").color }
    var rule: Color { token("rule").color }
    /// The world's signature colour (the gallery's `--wc`, the shelf jar).
    var signature: Color { (RGBA(css: tokens["wc"] ?? "") ?? token("accent")).color }
    var ring: Color { (RGBA(css: tokens["ring"] ?? "") ?? token("fg")).color }
    var ringWidth: Double { Double((tokens["ring-w"] ?? "3").replacingOccurrences(of: "px", with: "")) ?? 3 }
    /// Small capitals in the label face, at a size (`.kick`, button labels).
    func label(size: Double, relativeTo style: Font.TextStyle = .caption) -> Font {
        font("label", weight: Int(tokens["l-weight"] ?? "600") ?? 600, size: size, relativeTo: style)
    }
    func bodyFont(size: Double, weight: Int = 400, relativeTo style: Font.TextStyle = .body) -> Font {
        font("body", weight: weight, size: size, relativeTo: style)
    }
    var colorScheme: ColorScheme { dark ? .dark : .light }
}

/// A button in the theme's shape and type: filled accent (primary) or the surface colour.
struct ThemeButton: View {
    let title: String, theme: WorldTheme
    var primary = false
    let action: () -> Void
    var body: some View {
        let r = min(theme.radius("btn-radius"), 40)
        Button(action: action) {
            Text(title.uppercased())
                .font(theme.label(size: 15, relativeTo: .body))
                .tracking(theme.tracking("l-track", size: 15))
                .lineLimit(2).minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .foregroundStyle(primary ? theme.onAccent : theme.fg)
                .frame(maxWidth: .infinity, minHeight: 54)
                .padding(.vertical, 4)
                .padding(.horizontal, 14)
                .background(RoundedRectangle(cornerRadius: r).fill(primary ? theme.accent : theme.fg.opacity(0.08)))
                .contentShape(RoundedRectangle(cornerRadius: r))
        }
        .buttonStyle(PressStyle())
    }
}

/// Presses dip a little, like the web's buttons.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // a trackpad or mouse pointer lifts what it's over (iPad, N15)
            .hoverEffect(.lift)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// Overall progress: one slim jar per world. Found worlds come first, in the order they were found, each filled
/// with its own colour as its pictures are finished; worlds still to find are dashed outlines (`progressShelf`).
struct ProgressShelf: View {
    let progress: GameProgress, theme: WorldTheme
    var body: some View {
        let themes = GameData.shared.themes
        let order = progress.order + (0..<Game.worldCount).filter { !progress.order.contains($0) }
        Canvas { ctx, size in
            let n = Double(order.count), gap = 3.0
            let w = (size.width - gap * (n - 1)) / n, h = size.height
            for (k, wd) in order.enumerated() {
                let x = Double(k) * (w + gap)
                let jar = Path(roundedRect: CGRect(x: x, y: 0, width: w, height: h), cornerRadius: min(w / 2, 4))
                if progress.order.contains(wd) {
                    let done = Double(progress.doneCount(inWorld: wd)) / Double(Game.size(of: wd))
                    let col = themes[wd].signature
                    ctx.fill(jar, with: .color(theme.fg.opacity(0.06)))
                    if done > 0 {
                        let fh = max(2, h * done)
                        var c = ctx
                        c.clip(to: jar)
                        c.fill(Path(CGRect(x: x, y: h - fh, width: w, height: fh)), with: .color(col))
                    }
                    ctx.stroke(jar, with: .color(progress.isWorldDone(wd) ? col : theme.fg.opacity(0.35)), lineWidth: 1)
                } else {
                    ctx.stroke(jar, with: .color(theme.fg.opacity(0.22)), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                }
            }
        }
        .frame(height: 34)
        .accessibilityElement()
        .accessibilityLabel("\(progress.totals.pictures) of \(Game.levelCount) pictures, \(progress.totals.worlds) of \(Game.worldCount) worlds finished")
    }
}

// MARK: - per-world type styles from the web's theme CSS (Themes/styles.json, tools/export/styles.js)

/// One text style as the web computes it for a world, at a phone width (393) and an iPad width (1024).
struct WebTextStyle: Decodable {
    let color: String, size: Double, style: String, weight: Int, family: String
    let tracking: Double, lineHeight: Double
    let `case`: String
    /// The CSS transform's a, b, c, d (turns and slants).
    let transform: [Double]
    let stroke: Double, strokeColor: String
    let firstLetter: String?
}

struct WorldStyles: Decodable {
    struct World: Decodable { let world: Int; let phone: [String: WebTextStyle]; let ipad: [String: WebTextStyle] }
    let worlds: [World]

    @MainActor static let shared: WorldStyles = {
        let url = Bundle.main.resourceURL!.appendingPathComponent("Themes/styles.json")
        var all = (try? JSONDecoder().decode(WorldStyles.self, from: Data(contentsOf: url)))?.worlds ?? []
        // the menus' Bauhaus styles sit right after the real worlds, at GameData.menuWorld
        let menu = Bundle.main.resourceURL!.appendingPathComponent("Themes/menu-bauhaus.json")
        if all.count == GameData.menuWorld, let m = try? JSONDecoder().decode(MenuThemeFile.self, from: Data(contentsOf: menu)) {
            all.append(m.styles)
        }
        return WorldStyles(worlds: all)
    }()

    /// Every CSS font stack this world's styles use, as one string (to find which faces to load first).
    @MainActor static func familiesText(world w: Int) -> String {
        guard w < shared.worlds.count else { return "" }
        let x = shared.worlds[w]
        return (x.phone.values.map(\.family) + x.ipad.values.map(\.family)).joined(separator: "|")
    }

    /// A part's style for a world at a screen width: the size interpolated between the phone and iPad measures.
    func style(_ part: String, world w: Int, width: Double) -> (WebTextStyle, Double)? {
        guard w < worlds.count, let p = worlds[w].phone[part] else { return nil }
        let i = worlds[w].ipad[part] ?? p
        let t = max(0, min(1, (width - 393) / (1024 - 393)))
        return (p, p.size + (i.size - p.size) * t)
    }
}

/// Text in a world's own style for one part of a screen (the title logo, the gallery heading...), as its web theme
/// draws it: face, weight, slant, colour, case, tracking, a turn or slant, an outline, a coloured first letter.
struct StyledText: View {
    let text: String, part: String, theme: WorldTheme
    var width: Double = 393
    /// Overrides the measured size (the level header keeps its fixed size).
    var size: Double?
    var relativeTo: Font.TextStyle = .title

    var body: some View {
        if let found = WorldStyles.shared.style(part, world: theme.world, width: width) {
            let st = found.0, measured = found.1
            let weight = A11y.bold ? min(900, st.weight + 200) : st.weight
            let sz = size ?? measured
            let shown = st.case == "uppercase" ? text.uppercased() : st.case == "lowercase" ? text.lowercased() : text
            let color = (RGBA(css: st.color) ?? theme.token("fg")).color
            // the first family in the CSS stack that is bundled, else the first one iOS has (Hiragino, Didot...)
            let stack = st.family.split(separator: ",").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " '\"")) }
            let fam = stack.first { Fonts.postscript(family: $0, weight: weight) != nil } ?? stack.first ?? ""
            let system = Fonts.postscript(family: fam, weight: weight) == nil
                ? stack.first { UIFont.familyNames.contains($0) } : nil
            let italic = st.style == "italic"
            let face = system.flatMap { f in weight >= 600 ? UIFont.fontNames(forFamilyName: f).sorted().last : UIFont.fontNames(forFamilyName: f).sorted().first }
                ?? (italic ? (Fonts.italicPostscript(family: fam, weight: weight) ?? Fonts.postscript(family: fam, weight: weight))
                    : Fonts.postscript(family: fam, weight: weight))
            let synthItalic = italic && Fonts.italicPostscript(family: fam, weight: weight) == nil
            let font: Font = face.map { .custom($0, size: sz, relativeTo: relativeTo) } ?? .system(size: sz, weight: .bold)
            let tracking = st.tracking * sz / max(1, measured)
            let label = first(shown, st: st, base: color)
            let glyphs = Text(label).font(font).italic(synthItalic).tracking(tracking)
            ZStack {
                if st.stroke > 0, let sc = RGBA(css: st.strokeColor) {
                    // the web's -webkit-text-stroke, drawn as copies around the letters
                    let k = st.stroke * sz / max(1, measured)
                    ForEach(0..<8, id: \.self) { i in
                        let a = Double(i) * .pi / 4
                        Text(shown).font(font).italic(synthItalic).tracking(tracking).foregroundStyle(sc.color)
                            .offset(x: cos(a) * k, y: sin(a) * k)
                    }
                }
                glyphs.foregroundStyle(color)
            }
            .transformEffect(transform(st.transform))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        } else {
            Text(text).foregroundStyle(theme.fg)
        }
    }

    private func first(_ s: String, st: WebTextStyle, base: Color) -> AttributedString {
        var a = AttributedString(s)
        if let fl = st.firstLetter, let c = RGBA(css: fl), let r = a.characters.indices.first {
            a[r..<a.characters.index(after: r)].foregroundColor = c.color
        }
        return a
    }

    private func transform(_ m: [Double]) -> CGAffineTransform {
        guard m.count == 4, m != [1, 0, 0, 1] else { return .identity }
        return CGAffineTransform(a: m[0], b: m[1], c: m[2], d: m[3], tx: 0, ty: 0)
    }
}
