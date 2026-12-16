import SandfallKit
import SwiftUI
import UIKit

/// M8 (Dan, Dec 2026): before a level, the real museum artwork shows where the picture will be, with its credit,
/// then softens into the sand version and play begins. Tap to skip. Shown each time a level opens until the first
/// move is made in it (after that, in this launch, a restart goes straight to the sand).
/// Drawn in the board's own canvas, over the sand: a SwiftUI view placed over the Metal sand view isn't shown.
/// Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px); credits: Resources/Reveal/credits.json.
@MainActor
final class ArtworkReveal {
    let level: Int, image: UIImage, credit: (title: String, line: String)?
    private(set) var start: Date?
    private(set) var skipped: Date?

    init?(level: Int) {
        guard let img = Self.image(level) else { return nil }
        self.level = level; image = img; credit = Self.credit(level)
    }

    static let fadeIn = 0.35, blend = 1.1, skipBlend = 0.35
    /// How long the artwork rests before it blends into sand (debug `-revealHold <seconds>` for UI tests).
    static let hold = SandfallApp.arg("-revealHold").flatMap(Double.init) ?? 2.4
    static var total: Double { fadeIn + hold + blend }

    func begin() { if start == nil { start = Date() } }
    func skip() { if skipped == nil { skipped = Date() } }
    /// 0 = artwork fully shown, 1 = gone (sand).
    func blendAmount(at now: Date) -> Double {
        if let s = skipped { return min(1, max(0, now.timeIntervalSince(s) / Self.skipBlend)) }
        guard let st = start else { return 0 }
        return min(1, max(0, (now.timeIntervalSince(st) - Self.fadeIn - Self.hold) / Self.blend))
    }

    /// Draws the artwork into `rect` (the picture's square) of the board canvas.
    func draw(_ g: inout GraphicsContext, rect: CGRect, theme: WorldTheme, now: Date) {
        guard let st = start else { return }
        let b = blendAmount(at: now), fade = min(1, now.timeIntervalSince(st) / Self.fadeIn)
        let alpha = fade * (1 - b)
        guard alpha > 0.001 else { return }
        var ctx = g
        ctx.opacity = alpha
        ctx.clip(to: Path(rect))
        var pic = ctx
        if b > 0 { pic.addFilter(.blur(radius: b * rect.width / 40)) }
        pic.draw(ctx.resolve(Image(uiImage: image).resizable()), in: rect)
        guard let c = credit, b < 0.5 else { return }
        ctx.opacity = alpha * (1 - b * 2)
        let pad = 10.0, maxW = rect.width - 16 - pad * 2
        let t1 = ctx.resolve(Text(Self.clip(c.title, 46)).font(theme.body(weight: 700, size: 13)).foregroundColor(.white))
        let t2 = ctx.resolve(Text(Self.clip(c.line, 58)).font(theme.body(weight: 400, size: 11)).foregroundColor(.white))
        let s1 = t1.measure(in: CGSize(width: maxW, height: 40)), s2 = t2.measure(in: CGSize(width: maxW, height: 40))
        let w = max(s1.width, s2.width) + pad * 2, h = s1.height + s2.height + 2 + 14
        let box = CGRect(x: rect.minX + 8, y: rect.maxY - 8 - h, width: w, height: h)
        ctx.fill(Path(roundedRect: box, cornerRadius: 8), with: .color(.black.opacity(0.55)))
        ctx.draw(t1, in: CGRect(x: box.minX + pad, y: box.minY + 7, width: maxW, height: s1.height))
        ctx.draw(t2, in: CGRect(x: box.minX + pad, y: box.minY + 7 + s1.height + 2, width: maxW, height: s2.height))
    }

    private static func clip(_ s: String, _ n: Int) -> String { s.count <= n ? s : String(s.prefix(n - 1)).trimmingCharacters(in: .whitespaces) + "…" }

    // MARK: - data

    /// Debug `-noreveal` (and `-notips`, the App Store screenshots): straight to the sand.
    static let off = SandfallApp.args.contains("-noreveal") || SandfallApp.args.contains("-notips")
    /// Levels played in this launch (a move made): no artwork when they restart.
    nonisolated(unsafe) static var seen = Set<Int>()
    /// Whether this level should open with its artwork.
    static func wanted(_ level: Int, still: Bool) -> Bool { !still && !off && !seen.contains(level) && image(level) != nil }

    nonisolated static func key(_ level: Int) -> String { let p = Game.place(of: level); return "\(p.world + 1)-\(p.index + 1)" }
    nonisolated static func image(_ level: Int) -> UIImage? {
        guard let url = Bundle.main.url(forResource: key(level), withExtension: "webp", subdirectory: "Reveal") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    struct Credit: Decodable { let title: String; let artist: String?; let date: String?; let src: String?; let detail: Bool? }
    nonisolated(unsafe) private static var credits: [String: Credit]?
    static func credit(_ level: Int) -> (title: String, line: String)? {
        if credits == nil, let url = Bundle.main.url(forResource: "credits", withExtension: "json", subdirectory: "Reveal"),
           let d = try? Data(contentsOf: url) { credits = (try? JSONDecoder().decode([String: Credit].self, from: d)) ?? [:] }
        guard let c = credits?[key(level)] else { return nil }
        let museum = ["aic": "Art Institute of Chicago", "met": "The Metropolitan Museum of Art",
                      "cma": "Cleveland Museum of Art", "loc": "Library of Congress"][c.src ?? ""] ?? ""
        let who = [c.artist, c.date].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: ", ")
        let line = [who, museum].filter { !$0.isEmpty }.joined(separator: " · ") + (c.detail == true ? " (detail)" : "")
        return (c.title, line)
    }
}

/// The tap that skips the artwork; on top of the board until the artwork has gone, then removed.
struct RevealTapCatcher: View {
    let reveal: ArtworkReveal
    let side: Double
    @Binding var active: Bool

    var body: some View {
        Color.clear.frame(width: side, height: side).contentShape(Rectangle())
            .onTapGesture { reveal.skip(); finish(after: ArtworkReveal.skipBlend) }
            .accessibilityElement()
            .accessibilityLabel(reveal.credit.map { "\($0.title). \($0.line)" } ?? "Artwork")
            .accessibilityHint("Tap to start")
            .accessibilityIdentifier("reveal")
    }
    private func finish(after s: Double) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { active = false } }
}
