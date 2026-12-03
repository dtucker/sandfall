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
