import SandfallKit
import SwiftUI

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
    func font(_ token: String, weight: Int, size: Double, relativeTo style: Font.TextStyle) -> Font {
        if let fam = family(token), let ps = Fonts.postscript(family: fam, weight: weight) { return .custom(ps, size: size, relativeTo: style) }
        return .system(style, weight: weight >= 700 ? .bold : weight >= 600 ? .semibold : .regular)
    }
    var headingWeight: Int { Int(tokens["h-weight"] ?? "700") ?? 700 }
    var headingUppercase: Bool { tokens["h-case"] == "uppercase" }
    /// Letter spacing in points for a size, from an em token.
    func tracking(_ token: String, size: Double) -> Double { number(token, 0) * size }

    var fg: Color { token("fg").color }
    var muted: Color { token("muted").color }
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
                .lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(primary ? theme.onAccent : theme.fg)
                .frame(maxWidth: .infinity, minHeight: 54)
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
                    let done = Double(progress.doneCount(inWorld: wd)) / Double(Game.levelsPerWorld)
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
