import SandfallKit
import SwiftUI
import UIKit

/// M8 (Dan, Dec 2026): before a level, the real museum artwork shows where the picture will be, with its credit,
/// then softens into the sand version and play begins. N20 (Dan, 2026-12-20): first a museum wall plaque (artist,
/// nationality and dates, title and year, medium, museum) hangs on a plain wall in the picture's place while the jars
/// wait faded; then the artwork fades in with a small label, then it softens into sand. Tap to skip. Shown each time a level opens until the first
/// move is made in it (after that, in this launch, a restart goes straight to the sand).
/// Drawn in the board's own canvas, over the sand: a SwiftUI view placed over the Metal sand view isn't shown.
/// Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px); credits: Resources/Reveal/credits.json.
@MainActor
final class ArtworkReveal {
    let level: Int, image: UIImage, credit: (title: String, line: String)?, plaque: Plaque?
    private(set) var start: Date?
    private(set) var skipped: Date?

    init?(level: Int) {
        guard let img = Self.image(level) else { return nil }
        self.level = level; image = img; credit = Self.credit(level); plaque = Self.plaque(level)
    }

    static let fadeIn = 0.35, blend = 1.1, skipBlend = 0.35, toArt = 0.6
    /// How long the artwork rests before it blends into sand (debug `-revealHold <seconds>` for UI tests).
    static let hold = SandfallApp.arg("-revealHold").flatMap(Double.init) ?? 2.4
    /// How long the plaque hangs alone before the artwork fades in over it (debug `-plaqueHold <seconds>`).
    static let plaqueHold = SandfallApp.arg("-plaqueHold").flatMap(Double.init) ?? 2.2
    /// Seconds before the artwork itself starts: the plaque's time (none without a plaque).
    var lead: Double { plaque == nil ? 0 : Self.plaqueHold + Self.toArt }
    var total: Double { lead + Self.fadeIn + Self.hold + Self.blend }

    func begin() { if start == nil { start = Date() } }
    func skip() { if skipped == nil { skipped = Date() } }
    /// 0 = artwork fully shown, 1 = gone (sand).
    func blendAmount(at now: Date) -> Double {
        if let s = skipped { return min(1, max(0, now.timeIntervalSince(s) / Self.skipBlend)) }
        guard let st = start else { return 0 }
        return min(1, max(0, (now.timeIntervalSince(st) - lead - Self.fadeIn - Self.hold) / Self.blend))
    }
    /// 0 = plaque alone on the wall, 1 = the artwork has fully replaced it.
    func artAmount(at now: Date) -> Double {
        guard let st = start else { return 0 }
        if plaque == nil || skipped != nil { return 1 }
        return min(1, max(0, (now.timeIntervalSince(st) - Self.plaqueHold) / Self.toArt))
    }

    /// Draws the artwork into `rect` (the picture's square) of the board canvas.
    /// `board`, when given, is the whole board: everything but the picture waits faded while the plaque and the
    /// artwork show (the jars come up as the artwork softens into sand).
    func draw(_ g: inout GraphicsContext, rect: CGRect, theme: WorldTheme, now: Date, board: CGRect? = nil) {
        guard let st = start else { return }
        let b = blendAmount(at: now), fade = min(1, now.timeIntervalSince(st) / Self.fadeIn)
        let a = artAmount(at: now)
        let alpha = fade * (1 - b)
        guard alpha > 0.001 else { return }
        if let board {
            var dim = g
            dim.opacity = alpha * 0.55
            var room = Path(board); room.addRect(rect)
            dim.fill(room, with: .color(theme.page.color), style: FillStyle(eoFill: true))
        }
        var ctx = g
        ctx.opacity = alpha
        ctx.clip(to: Path(rect))
        if let pl = plaque, a < 1 {
            // the wall, and the plaque on it; the artwork fades in over them
            ctx.fill(Path(rect), with: .color(Self.wall))
            Self.drawPlaque(pl, in: &ctx, rect: rect)
        }
        var pic = ctx
        pic.opacity = alpha * a
        if b > 0 { pic.addFilter(.blur(radius: b * rect.width / 40)) }
        if a > 0 { pic.draw(ctx.resolve(Image(uiImage: image).resizable()), in: rect) }
        guard let c = credit, b < 0.5, a > 0 else { return }
        ctx.opacity = alpha * a * (1 - b * 2)
        Self.drawLabel(c, in: &ctx, rect: rect)
    }

    // MARK: - the plaque (N20)

    /// Museum facts for the plaque: one look in every world (a museum's own label, not the world's style).
    struct Plaque: Equatable { let artist: String?; let bio: String?; let title: String; let date: String?; let medium: String?; let museum: String }
    static let wall = Color(red: 0.91, green: 0.875, blue: 0.776)
    static let card = Color(red: 0.984, green: 0.973, blue: 0.941)
    static let ink = Color(red: 0.133, green: 0.133, blue: 0.188), soft = Color(red: 0.41, green: 0.39, blue: 0.36)
    static let rule = Color(red: 0.77, green: 0.59, blue: 0.16), edge = Color(red: 0.80, green: 0.76, blue: 0.67)
    static func serif(_ size: Double, bold: Bool = false) -> Font { .custom(bold ? "EBGaramond-SemiBold" : "EBGaramond-Regular", fixedSize: size) }
    static func caps(_ size: Double) -> Font { .custom("ArchivoSemiBold-SemiBold", fixedSize: size) }

    /// The card, centred on the wall; sized from the picture so it reads the same on every phone and iPad.
    static func drawPlaque(_ p: Plaque, in g: inout GraphicsContext, rect: CGRect) {
        let u = rect.width / 330          // 1 at a 330-pt picture
        let pad = 20 * u, w = min(rect.width * 0.84, 320 * u), tw = w - pad * 2
        var lines: [(GraphicsContext.ResolvedText, Double)] = []   // text and the gap above it
        let r = g
        func add(_ t: Text, gap: Double) { lines.append((r.resolve(t), gap)) }
        // anonymous works (much folk art and textile) have no artist line: the title leads
        if let a = p.artist { add(Text(a.uppercased()).font(caps(11 * u)).tracking(1.6 * u).foregroundColor(ink), gap: 0) }
        if let b = p.bio { add(Text(b).font(serif(13 * u)).foregroundColor(soft), gap: 3 * u) }
        let name: Text = Text(p.title).font(serif(19 * u, bold: true)).foregroundColor(ink)
        let year: Text = Text(p.date.map { ", " + $0 } ?? "").font(serif(19 * u)).foregroundColor(ink)
        add(name + year, gap: lines.isEmpty ? 0 : 14 * u)
        if let m = p.medium { add(Text(m).font(serif(14 * u)).foregroundColor(ink), gap: 6 * u) }
        let ruleGap = 12 * u
        add(Text(p.museum).font(serif(13 * u)).foregroundColor(soft), gap: ruleGap + 2 + 8 * u)
        let sizes = lines.map { $0.0.measure(in: CGSize(width: tw, height: 200 * u)) }
        var body: Double = 0
        for (l, sz) in zip(lines, sizes) { body += l.1 + Double(sz.height) }
        let h = pad * 2 + body
        let box = CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
        var sh = g
        sh.addFilter(.shadow(color: .black.opacity(0.22), radius: 9 * u, x: 0, y: 4 * u))
        sh.fill(Path(box), with: .color(card))
        g.stroke(Path(box), with: .color(edge), lineWidth: 0.75)
        var y = box.minY + pad
        for (i, ((t, gap), s)) in zip(lines, sizes).enumerated() {
            y += gap
            if i == lines.count - 1 {   // the gold rule above the museum's name
                let ry = y - 8 * u - 1
                g.fill(Path(CGRect(x: box.minX + pad, y: ry, width: 34 * u, height: 1.5)), with: .color(rule))
            }
            g.draw(t, in: CGRect(x: box.minX + pad, y: y, width: tw, height: s.height))
            y += s.height
        }
    }

    /// The small label on the artwork while it shows: a cream card in the picture's lower left.
    static func drawLabel(_ c: (title: String, line: String), in g: inout GraphicsContext, rect: CGRect) {
        let u = rect.width / 330, pad = 9 * u, maxW = rect.width - 16 * u - pad * 2
        let t1 = g.resolve(Text(clip(c.title, 46)).font(serif(14 * u, bold: true)).foregroundColor(ink))
        let t2 = g.resolve(Text(clip(c.line, 58)).font(serif(12 * u)).foregroundColor(soft))
        let s1 = t1.measure(in: CGSize(width: maxW, height: 40 * u)), s2 = t2.measure(in: CGSize(width: maxW, height: 40 * u))
        let w = max(s1.width, s2.width) + pad * 2, h = s1.height + s2.height + 1 + pad * 1.4
        let box = CGRect(x: rect.minX + 8 * u, y: rect.maxY - 8 * u - h, width: w, height: h)
        var sh = g
        sh.addFilter(.shadow(color: .black.opacity(0.25), radius: 5 * u, x: 0, y: 2 * u))
        sh.fill(Path(box), with: .color(card.opacity(0.94)))
        g.draw(t1, in: CGRect(x: box.minX + pad, y: box.minY + pad * 0.7, width: maxW, height: s1.height))
        g.draw(t2, in: CGRect(x: box.minX + pad, y: box.minY + pad * 0.7 + s1.height + 1, width: maxW, height: s2.height))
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

    struct Credit: Decodable { let title: String; let artist: String?; let date: String?; let src: String?; let detail: Bool?
                               let medium: String?; let bio: String? }
    nonisolated(unsafe) private static var credits: [String: Credit]?
    static func raw(_ level: Int) -> Credit? {
        if credits == nil, let url = Bundle.main.url(forResource: "credits", withExtension: "json", subdirectory: "Reveal"),
           let d = try? Data(contentsOf: url) { credits = (try? JSONDecoder().decode([String: Credit].self, from: d)) ?? [:] }
        return credits?[key(level)]
    }
    static func museum(_ c: Credit) -> String {
        ["aic": "Art Institute of Chicago", "met": "The Metropolitan Museum of Art",
         "cma": "Cleveland Museum of Art", "loc": "Library of Congress"][c.src ?? ""] ?? ""
    }
    static func credit(_ level: Int) -> (title: String, line: String)? {
        guard let c = raw(level) else { return nil }
        let who = [c.artist, c.date].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: ", ")
        let line = [who, museum(c)].filter { !$0.isEmpty }.joined(separator: " · ") + (c.detail == true ? " (detail)" : "")
        return (c.title, line)
    }
    /// The plaque's facts; none (straight to the artwork) when the credit has no museum.
    static func plaque(_ level: Int) -> Plaque? {
        guard let c = raw(level), !museum(c).isEmpty else { return nil }
        let some = { (s: String?) in s.flatMap { $0.isEmpty ? nil : $0 } }
        let where_ = museum(c) + (c.detail == true ? " · detail" : "")
        return Plaque(artist: some(c.artist).map { clip($0, 48) }, bio: some(c.bio), title: clip(c.title, 70), date: some(c.date),
                      medium: some(c.medium).map { clip($0, 80) }, museum: where_)
    }
    /// What VoiceOver reads for the artwork: the plaque, in order.
    var spoken: String {
        guard let p = plaque else { return credit.map { "\($0.title). \($0.line)" } ?? "Artwork" }
        return [p.title, p.date, p.artist, p.bio, p.medium, p.museum].compactMap { $0 }.joined(separator: ". ")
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
            .accessibilityLabel(reveal.spoken)
            .accessibilityHint("Tap to start")
            .accessibilityIdentifier("reveal")
    }
    private func finish(after s: Double) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { active = false } }
}
