import SandfallKit
import SwiftUI
import UIKit

/// The intro before a level (M8, N20; Dan, Dec 2026). N20d (Dan, 2026-12-21): the real museum artwork shows where the
/// picture will be, and its museum plaque (artist, nationality and dates, title and year, medium, museum) hangs on a
/// little nail where the jars will be. One tap: the plaque swings off its nail and drops away, the painting crumbles
/// into grains that fall into the sand, and the jars hop in, one after another. Nothing else takes a tap while it's
/// up; "Tap to continue" shows after 20 s. Owned by the level screen (`Intro`). Shown each time a level opens until
/// the first move is made in it (after that, in this launch, a restart goes straight to the sand).
/// Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px); credits: Resources/Reveal/credits.json.
@MainActor
final class ArtworkReveal {
    let level: Int, image: UIImage, credit: (title: String, line: String)?, plaque: Plaque?
    private(set) var start: Date?
    /// When the player tapped.
    private(set) var tapped: Date?
    private var laid: (size: CGSize, card: CGRect, lines: [Line], u: Double)?
    /// The painting's average colour in a GRID x GRID mesh (for the falling grains) and each cell's crumble order.
    private let cellColor: [Color], cellAt: [Double]
    static let GRID = 28

    init?(level: Int) {
        guard let img = Self.image(level) else { return nil }
        self.level = level; image = img; credit = Self.credit(level); plaque = Self.plaque(level)
        cellColor = Self.cellColors(img, Self.GRID)
        var rng = SplitMix(seed: UInt64(level &* 2654435761 &+ 7))
        let n = Self.GRID
        // top rows go first with a ragged edge, as if the picture were poured out from the top
        cellAt = (0..<(n * n)).map { i in 0.62 * Double(i / n) / Double(n - 1) + 0.38 * rng.unit() }
    }

    static let fadeIn = 0.45
    /// After a tap: the plaque's swing and fall, the painting's crumble, the jars' arrival; done at `outro`.
    static let swing = 0.42, fall = 0.6, crumble = 1.25, crumbleFrom = 0.12, jarsFrom = 0.75, jarsStep = 0.055, jarsHop = 0.55
    static let outro = 2.1
    /// After this long waiting, a quiet "Tap to continue" shows.
    static let nudge = 20.0
    /// UI tests: `-revealAuto` (or `-revealHold <s>`) taps by itself after that many seconds.
    static let autoHold: Double? = SandfallApp.arg("-revealHold").flatMap(Double.init) ?? (SandfallApp.args.contains("-revealAuto") ? 3.0 : nil)

    func begin() { if start == nil { start = Date() } }
    /// The player's tap; false once it has already been tapped.
    @discardableResult func tap(at now: Date = Date()) -> Bool { guard tapped == nil else { return false }; tapped = now; return true }
    func since(_ now: Date) -> Double? { tapped.map { now.timeIntervalSince($0) } }
    /// "Tap to continue": after 20 s of waiting, fading in.
    func nudgeAmount(at now: Date) -> Double {
        guard let st = start, tapped == nil else { return 0 }
        return min(1, max(0, (now.timeIntervalSince(st) - Self.nudge) / 0.8))
    }
    /// 0 = the painting whole, 1 = all crumbled away.
    func crumbleAmount(at now: Date) -> Double {
        guard let t = since(now) else { return 0 }
        return min(1, max(0, (t - Self.crumbleFrom) / Self.crumble))
    }
    /// How far the jars have come in, for a jar `order` places along (0 = not yet, 1 = settled); 1 once done.
    func jarIn(at now: Date, order: Int) -> Double {
        guard let t = since(now) else { return 0 }
        return min(1, max(0, (t - Self.jarsFrom - Double(order) * Self.jarsStep) / Self.jarsHop))
    }
    var done: Bool { since(Date()).map { $0 >= Self.outro } ?? false }
    static func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
    /// A springy arrival: overshoots a little, then settles (0 -> 1).
    static func spring(_ x: Double) -> Double { x >= 1 ? 1 : 1 - exp(-6 * x) * cos(9 * x) }

    // MARK: - drawing

    /// Draws the painting into `pic` (the picture's square), with its crumble, and the plaque centred in `below`
    /// (where the jars go; for a board without jars, the lower part of the picture), with its swing and fall.
    func draw(_ g: inout GraphicsContext, pic: CGRect, below: CGRect, theme: WorldTheme, now: Date) {
        guard let st = start else { return }
        let fade = Self.ease(min(1, now.timeIntervalSince(st) / Self.fadeIn))
        let t = since(now)
        // the backdrop that hides the jars' places until they hop in
        let cover = 1 - Self.ease(min(1, max(0, ((t ?? 0) - 0.45) / 0.35)))
        if cover > 0.001 {
            var b = g
            b.opacity = fade * cover
            b.fill(Path(below), with: .color(theme.page.color))
        }
        drawPainting(&g, pic: pic, now: now, fade: fade)
        if let p = plaque { drawPlaqueMoving(p, in: &g, area: below, theme: theme, now: now, fade: fade) }
    }

    private func drawPainting(_ g: inout GraphicsContext, pic: CGRect, now: Date, fade: Double) {
        let c = crumbleAmount(at: now)
        guard c < 1 else { return }
        let n = Self.GRID, cw = pic.width / Double(n), ch = pic.height / Double(n)
        g.drawLayer { l in
            l.opacity = fade
            l.clip(to: Path(pic))
            l.draw(l.resolve(Image(uiImage: image).resizable()), in: pic)
            guard c > 0 else { return }
            // the cells already gone: punched out, so the sand shows through
            var gone = Path()
            for i in 0..<(n * n) where cellAt[i] < c * 1.0 {
                gone.addRect(CGRect(x: pic.minX + Double(i % n) * cw - 0.3, y: pic.minY + Double(i / n) * ch - 0.3, width: cw + 0.6, height: ch + 0.6))
            }
            l.blendMode = .destinationOut
            l.fill(gone, with: .color(.black))
        }
        guard c > 0 else { return }
        // ...and each falls as a grain into the sand for a moment
        let life = 0.32 / Self.crumble   // in crumble units
        var gr = g
        for i in 0..<(n * n) {
            let a = c - cellAt[i]
            guard a > 0, a < life else { continue }
            let u = a / life, x = pic.minX + (Double(i % n) + 0.5) * cw, y0 = pic.minY + (Double(i / n) + 0.5) * ch
            let y = y0 + u * u * pic.height * 0.22, s = cw * (0.85 - 0.45 * u)
            gr.opacity = fade * (1 - u)
            gr.fill(Path(CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)), with: .color(cellColor[i]))
        }
    }

    /// The plaque on its nail: still, then (after the tap) a swing round its nail and a fall out of sight.
    private func drawPlaqueMoving(_ p: Plaque, in g: inout GraphicsContext, area: CGRect, theme: WorldTheme, now: Date, fade: Double) {
        let t = since(now) ?? 0
        // laid out once per size (measuring the wrapped lines every frame would be wasteful)
        if laid?.size != area.size { let l = Self.layout(p, in: &g, area: area); laid = (area.size, l.0.offsetBy(dx: -area.minX, dy: -area.minY), l.1, l.2) }
        let card = laid!.card.offsetBy(dx: area.minX, dy: area.minY), lines = laid!.lines, u = laid!.u
        let nail = CGPoint(x: card.midX, y: card.minY - 10 * u)
        var angle = 0.0, drop = 0.0, alpha = fade
        if tapped != nil {
            if t < Self.swing {
                // unhooked on one side: it swings round its nail, a little wobble
                let k = t / Self.swing
                angle = 16 * sin(k * .pi * 0.5) + 4 * sin(k * .pi * 3) * (1 - k)
            } else {
                // the nail lets go: it drops, turning, and fades
                let k = min(1, (t - Self.swing) / Self.fall)
                angle = 16 + 22 * k
                drop = k * k * (area.height + card.height)
                alpha *= 1 - Self.ease(k)
            }
        }
        guard alpha > 0.001 else { return }
        var c = g
        c.opacity = alpha
        // the nail (stays put)
        if tapped == nil || t < Self.swing {
            c.fill(Path(ellipseIn: CGRect(x: nail.x - 3.5 * u, y: nail.y - 3.5 * u, width: 7 * u, height: 7 * u)), with: .color(Self.brass))
        }
        c.translateBy(x: nail.x, y: nail.y + drop)
        c.rotate(by: .degrees(angle))
        c.translateBy(x: -nail.x, y: -nail.y)
        // its two strings to the nail
        var str = Path()
        str.move(to: CGPoint(x: card.minX + card.width * 0.22, y: card.minY)); str.addLine(to: nail)
        str.addLine(to: CGPoint(x: card.maxX - card.width * 0.22, y: card.minY))
        c.stroke(str, with: .color(Self.soft.opacity(0.55)), lineWidth: 1)
        Self.drawCard(card, lines: lines, u: u, in: &c)
        let nudge = nudgeAmount(at: now)
        if nudge > 0 {
            var n = g
            n.opacity = fade * nudge
            let tt = n.resolve(Text("TAP TO CONTINUE").font(Self.caps(10 * u)).tracking(2 * u).foregroundColor(Self.soft))
            let sz = tt.measure(in: CGSize(width: area.width, height: 40))
            n.draw(tt, in: CGRect(x: area.midX - sz.width / 2, y: min(card.maxY + 12 * u, area.maxY - sz.height - 4), width: sz.width, height: sz.height))
        }
    }

    // MARK: - the plaque

    /// Museum facts for the plaque: one look in every world (a museum's own label, not the world's style).
    struct Plaque: Equatable { let artist: String?; let bio: String?; let title: String; let date: String?; let medium: String?; let museum: String }
    static let card = Color(red: 0.984, green: 0.973, blue: 0.941)
    static let ink = Color(red: 0.133, green: 0.133, blue: 0.188), soft = Color(red: 0.41, green: 0.39, blue: 0.36)
    static let rule = Color(red: 0.77, green: 0.59, blue: 0.16), edge = Color(red: 0.82, green: 0.78, blue: 0.69)
    static let brass = Color(red: 0.70, green: 0.53, blue: 0.20)
    static func serif(_ size: Double, bold: Bool = false) -> Font { .custom(bold ? "EBGaramond-SemiBold" : "EBGaramond-Regular", fixedSize: size) }
    static func caps(_ size: Double) -> Font { .custom("ArchivoSemiBold-SemiBold", fixedSize: size) }

    typealias Line = (text: GraphicsContext.ResolvedText, size: CGSize, gap: Double, rule: Bool)
    /// The card's size and lines, centred in `area`: sized from the area's width, shrunk to fit its height.
    static func layout(_ p: Plaque, in g: inout GraphicsContext, area: CGRect) -> (CGRect, [Line], Double) {
        var u = min(area.width / 330, 1.6)
        for _ in 0..<4 {
            let (card, lines) = build(p, in: &g, area: area, u: u)
            if card.height <= area.height - 34 * u || u < 0.6 { return (card, lines, u) }
            u *= max(0.7, (area.height - 34 * u) / card.height)
        }
        let (card, lines) = build(p, in: &g, area: area, u: u)
        return (card, lines, u)
    }

    private static func build(_ p: Plaque, in g: inout GraphicsContext, area: CGRect, u: Double) -> (CGRect, [Line]) {
        let w = min(area.width * 0.86, 330 * u), pad = 22 * u, tw = w - pad * 2
        var out: [Line] = []
        let r = g
        /// One item of the plaque, wrapped by hand into centred lines (a canvas doesn't centre wrapped text): each
        /// word keeps its own font and colour.
        func add(_ parts: [(String, Font, Color, Double)], gap: Double, rule: Bool = false) {
            var words: [(String, Font, Color, Double)] = []
            for (s, f, c, k) in parts { for w in s.split(separator: " ") { words.append((String(w), f, c, k)) } }
            func text(_ ws: ArraySlice<(String, Font, Color, Double)>) -> Text {
                var t = Text("")
                for (i, w) in ws.enumerated() { t = t + Text((i == 0 ? "" : " ") + w.0).font(w.1).foregroundColor(w.2).tracking(w.3) }
                return t
            }
            var i = 0, first = true
            while i < words.count {
                var j = i + 1
                while j < words.count, r.resolve(text(words[i...j])).measure(in: CGSize(width: 10_000, height: 400)).width <= tw { j += 1 }
                let rt = r.resolve(text(words[i..<j]))
                out.append((rt, rt.measure(in: CGSize(width: 10_000, height: 400 * u)), first ? gap : 0, first && rule))
                first = false; i = j
            }
        }
        // anonymous works (much folk art and textile) have no artist line: the title leads
        if let a = p.artist { add([(a.uppercased(), caps(10.5 * u), ink, 1.8 * u)], gap: 0) }
        if let b = p.bio { add([(b, serif(13 * u), soft, 0)], gap: 2 * u) }
        add([(p.title + (p.date == nil ? "" : ","), serif(19 * u, bold: true), ink, 0)] + (p.date.map { [($0, serif(19 * u), ink, 0)] } ?? []),
            gap: out.isEmpty ? 0 : 10 * u)
        if let m = p.medium { add([(m, serif(14 * u), soft, 0)], gap: 4 * u) }
        add([(p.museum, serif(12.5 * u), soft, 0)], gap: 22 * u, rule: true)
        let h = pad * 2 + out.reduce(0.0) { $0 + $1.gap + Double($1.size.height) }
        let card = CGRect(x: area.midX - w / 2, y: area.midY - h / 2 + 6 * u, width: w, height: h)
        return (card, out)
    }

    /// The card itself: a soft shadow, a hairline edge, the lines centred, a short gold rule above the museum.
    static func drawCard(_ box: CGRect, lines: [Line], u: Double, in g: inout GraphicsContext) {
        var sh = g
        sh.addFilter(.shadow(color: .black.opacity(0.18), radius: 10 * u, x: 0, y: 5 * u))
        sh.fill(Path(roundedRect: box, cornerRadius: 2 * u), with: .color(Self.card))
        g.stroke(Path(roundedRect: box.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 2 * u), with: .color(edge), lineWidth: 1)
        g.stroke(Path(roundedRect: box.insetBy(dx: 5 * u, dy: 5 * u), cornerRadius: 1), with: .color(edge.opacity(0.6)), lineWidth: 0.6)
        var y = box.minY + 22 * u
        for l in lines {
            y += l.gap
            if l.rule {
                g.fill(Path(CGRect(x: box.midX - 15 * u, y: y - l.gap / 2 - 0.75, width: 30 * u, height: 1.5)), with: .color(rule))
            }
            g.draw(l.text, in: CGRect(x: box.midX - Double(l.size.width) / 2, y: y, width: Double(l.size.width), height: Double(l.size.height)))
            y += Double(l.size.height)
        }
    }

    /// The painting's average colours in an n x n mesh.
    nonisolated static func cellColors(_ img: UIImage, _ n: Int) -> [Color] {
        guard let cg = img.cgImage else { return Array(repeating: .gray, count: n * n) }
        var px = [UInt8](repeating: 0, count: n * n * 4)
        let ok = px.withUnsafeMutableBytes { buf -> Bool in
            guard let ctx = CGContext(data: buf.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))
            return true
        }
        guard ok else { return Array(repeating: .gray, count: n * n) }
        return (0..<(n * n)).map { i in Color(red: Double(px[i * 4]) / 255, green: Double(px[i * 4 + 1]) / 255, blue: Double(px[i * 4 + 2]) / 255) }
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

/// The intro before a level, owned by the level screen: a full-screen catcher takes every tap while it's up.
@MainActor @Observable
final class Intro {
    private(set) var reveal: ArtworkReveal?
    private(set) var active = false

    /// Called when a level's board appears.
    func start(level: Int, still: Bool) {
        guard reveal == nil, ArtworkReveal.wanted(level, still: still), let r = ArtworkReveal(level: level) else { return }
        r.begin(); reveal = r; active = true
        #if DEBUG
        StallWatch.shared.mark("plaque \(level)")
        #endif
        if let hold = ArtworkReveal.autoHold {   // UI tests
            DispatchQueue.main.asyncAfter(deadline: .now() + hold) { [weak self] in self?.tap() }
        }
    }

    func tap() {
        guard active, let r = reveal, r.tap() else { return }
        #if DEBUG
        StallWatch.shared.mark("intro tap")
        #endif
        DispatchQueue.main.asyncAfter(deadline: .now() + ArtworkReveal.outro) { [weak self] in self?.active = false }
    }
}

/// A small seeded random source (the crumble's order is the same each time a level opens).
struct SplitMix {
    var s: UInt64
    init(seed: UInt64) { s = seed }
    mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}

/// Takes every tap on the screen while the intro is up (nothing else can be touched); each tap moves it on.
struct IntroTapCatcher: View {
    let intro: Intro
    var body: some View {
        if intro.active, let r = intro.reveal {
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .onTapGesture { intro.tap() }
                .accessibilityElement()
                .accessibilityLabel(r.spoken)
                .accessibilityHint("Tap to continue")
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("reveal")
        }
    }
}
