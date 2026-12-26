import SandfallKit
import SwiftUI
import UIKit

/// The intro before a level (M8, N20; Dan, Dec 2026). N20d (Dan, 2026-12-21): the real museum artwork shows where the
/// picture will be, and its museum plaque (artist, nationality and dates, title and year, medium, museum) hangs on a
/// little nail where the jars will be. N23 (Dan, 2026-12-23): the player swipes the plaque, which swings with the finger
/// round its nail; swung or pulled far enough, or flung, it comes off and flies away with the swipe, the painting
/// crumbles into grains that fall into the sand, and the jars hop in, one after another. A tap or small swipe only sets
/// it swinging. Nothing else takes a touch while it's up; "Swipe the sign away" shows after 20 s (or just after a try
/// that didn't knock it off). Owned by the level screen (`Intro`). Shown each time a level opens until
/// the first move is made in it (after that, in this launch, a restart goes straight to the sand).
/// Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px); credits: Resources/Reveal/credits.json.
@MainActor
final class ArtworkReveal {
    let level: Int, image: UIImage, credit: (title: String, line: String)?, plaque: Plaque?
    private(set) var start: Date?
    /// When the plaque came off its nail (the painting crumbles and the jars come in from then).
    private(set) var tapped: Date?
    /// Where the board's canvas sits on screen (global points), so a swipe on the full-screen catcher lands on the plaque.
    var origin: CGPoint = .zero
    /// The plaque's own motion (N23, Dan 2026-12-23: "how I swipe on it controls how it moves and I have to move it
    /// enough to knock it off"): it hangs from its nail as a pendulum; held, it follows the finger round the nail and
    /// stretches its strings a little; swung or pulled far enough, or flung, it comes off and flies with the swipe.
    private(set) var swing = Swing()
    struct Swing {
        var angle = 0.0, spin = 0.0          // radians round the nail, and how fast
        var stretch = 0.0                    // points the strings give when pulled
        var grab: (from: CGPoint, angle: Double)?   // where the finger took hold (canvas points) and the angle then
        var finger: [(p: CGPoint, t: Date)] = []    // the last few finger points (for the fling)
        var free: (centre: CGPoint, v: CGVector, angle: Double, spin: Double)?  // off the nail
        var last: Date?
        var pokedAt: Date?                   // a swipe or tap that didn't knock it off (the hint comes sooner)
    }
    /// How far it must swing (radians) or the strings stretch (points, at u = 1) before it comes off; a fling this fast
    /// (points a second) with some swing knocks it off too.
    static let offAngle = 0.72, offStretch = 44.0, offFling = 850.0
    private var laid: (size: CGSize, card: CGRect, lines: [Line], u: Double)?
    /// The plaque's card where it hangs, in canvas points (set as it's drawn).
    private var hung: CGRect?
    var onHung: ((CGRect) -> Void)?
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
    /// After the plaque comes off: the painting's crumble, the jars' arrival; done at `outro`.
    static let crumble = 1.25, crumbleFrom = 0.12, jarsFrom = 0.75, jarsStep = 0.055, jarsHop = 0.55
    static let outro = 2.1
    /// After this long waiting, "Swipe the sign away" shows and the sign gives a little swing by itself, again every
    /// `wobbleEvery` s (Dan, 2026-12-25: it must become clear what to do); sooner once a swipe or tap didn't knock it off.
    static let nudge = 5.0, nudgeAfterPoke = 1.2, wobbleEvery = 6.0
    /// UI tests: `-revealAuto` (or `-revealHold <s>`) taps by itself after that many seconds.
    static let autoHold: Double? = SandfallApp.arg("-revealHold").flatMap(Double.init) ?? (SandfallApp.args.contains("-revealAuto") ? 3.0 : nil)

    func begin() { if start == nil { start = Date() } }
    /// Off the nail: the crumble and the jars start. With no swipe behind it (VoiceOver, UI tests) it's flung to the
    /// right. False once it has already come off.
    @discardableResult func letGo(at now: Date = Date(), velocity: CGVector = CGVector(dx: 520, dy: -260)) -> Bool {
        guard tapped == nil else { return false }
        tapped = now
        if let card = hung {
            let nail = CGPoint(x: card.midX, y: card.minY - 10 * u)
            let centre = CGPoint(x: card.midX, y: card.midY + swing.stretch)
            let r = centre.y - nail.y, a = swing.angle
            let c = CGPoint(x: nail.x - r * sin(a), y: nail.y + r * cos(a))
            swing.free = (c, velocity, a, swing.spin + Double(velocity.dx) / 260)
        }
        swing.grab = nil
        return true
    }
    func since(_ now: Date) -> Double? { tapped.map { now.timeIntervalSince($0) } }
    /// "Swipe the sign away": after 5 s of waiting (or just after a try that didn't knock it off), fading in.
    func nudgeAmount(at now: Date) -> Double {
        guard let st = start, tapped == nil else { return 0 }
        let wait = swing.pokedAt.map { now.timeIntervalSince($0) - Self.nudgeAfterPoke } ?? -1e9
        return min(1, max(0, max(now.timeIntervalSince(st) - Self.nudge, wait) / 0.8))
    }

    /// The sign's own little swing while the hint shows (drawn only; the finger takes over at once).
    func wobble(at now: Date) -> Double {
        guard let st = start, tapped == nil, swing.grab == nil, !Settings.reduceMotion else { return 0 }
        let t = now.timeIntervalSince(st) - Self.nudge
        guard t > 0 else { return 0 }
        let k = t.truncatingRemainder(dividingBy: Self.wobbleEvery)
        return 0.22 * sin(2 * .pi * k / 1.15) * exp(-k / 0.8)
    }

    // MARK: - the swipe

    private var u: Double { laid?.u ?? 1 }
    private var nail: CGPoint? { hung.map { CGPoint(x: $0.midX, y: $0.minY - 10 * u) } }
    /// A finger down (global points): it takes hold if it lands on the plaque (or near it).
    func touchDown(_ global: CGPoint, at now: Date) {
        guard tapped == nil, let card = hung else { return }
        let p = CGPoint(x: global.x - origin.x, y: global.y - origin.y)
        swing.finger = [(p, now)]
        // the card as it hangs now (rotated round the nail); a generous margin round it
        if let n = nail, Self.rotated(p, about: n, by: -swing.angle).map({ card.insetBy(dx: -24 * u, dy: -24 * u).contains($0) }) ?? false {
            swing.grab = (p, swing.angle)
        }
    }
    func touchMoved(_ global: CGPoint, at now: Date) {
        guard tapped == nil, let g = swing.grab, let n = nail else { return }
        let p = CGPoint(x: global.x - origin.x, y: global.y - origin.y)
        swing.finger.append((p, now)); if swing.finger.count > 6 { swing.finger.removeFirst() }
        // round the nail: the grabbed point keeps its bearing from the nail
        let a0 = atan2(Double(g.from.x - n.x), Double(g.from.y - n.y)), a1 = atan2(Double(p.x - n.x), Double(p.y - n.y))
        var d = a0 - a1; while d > .pi { d -= 2 * .pi }; while d < -.pi { d += 2 * .pi }
        let target = g.angle + d
        let dt = max(1.0 / 240, now.timeIntervalSince(swing.last ?? now))
        swing.spin = (target - swing.angle) / dt * 0.5 + swing.spin * 0.5
        swing.angle = target
        // pulled away from the nail: the strings give, stiffer the more they give
        let r0 = hypot(Double(g.from.x - n.x), Double(g.from.y - n.y)), r1 = hypot(Double(p.x - n.x), Double(p.y - n.y))
        let pull = max(0, r1 - r0)
        swing.stretch = Self.offStretch * u * 1.25 * (1 - exp(-pull / (Self.offStretch * u * 1.4)))
        swing.last = now
        if abs(swing.angle) > Self.offAngle || swing.stretch > Self.offStretch * u {
            letGo(at: now, velocity: fingerVelocity())
        }
    }
    /// The finger up: flung hard enough (with some swing), it comes off; otherwise it swings back. A tap that took no
    /// hold pokes it a little, towards the side it was tapped.
    func touchUp(_ global: CGPoint, at now: Date) {
        guard tapped == nil else { return }
        let p = CGPoint(x: global.x - origin.x, y: global.y - origin.y)
        let v = fingerVelocity()
        if swing.grab != nil, hypot(Double(v.dx), Double(v.dy)) > Self.offFling, abs(swing.angle) > 0.18 || swing.stretch > 10 * u {
            letGo(at: now, velocity: v); return
        }
        if swing.grab == nil, let n = nail { swing.spin += (p.x < n.x ? -1 : 1) * 2.2 }
        swing.grab = nil
        swing.pokedAt = now
    }
    private func fingerVelocity() -> CGVector {
        guard let a = swing.finger.first, let b = swing.finger.last, b.t > a.t else { return .zero }
        let dt = b.t.timeIntervalSince(a.t)
        return CGVector(dx: (b.p.x - a.p.x) / dt, dy: (b.p.y - a.p.y) / dt)
    }
    static func rotated(_ p: CGPoint, about c: CGPoint, by a: Double) -> CGPoint? {
        let x = Double(p.x - c.x), y = Double(p.y - c.y)
        return CGPoint(x: c.x + x * cos(a) - y * sin(a), y: c.y + x * sin(a) + y * cos(a))
    }
    /// Moves the plaque on to `now`: a damped pendulum on its nail (strings springing back), or a body in flight.
    private func step(to now: Date, area: CGRect) {
        let from = swing.last ?? now
        var t = min(0.1, now.timeIntervalSince(from))
        swing.last = now
        guard swing.grab == nil || swing.free != nil else { return }
        let h = 1.0 / 240
        while t > 0 {
            let dt = min(h, t); t -= dt
            if var f = swing.free {
                f.v.dy += 2600 * u * dt
                f.centre.x += f.v.dx * dt; f.centre.y += f.v.dy * dt
                f.angle += f.spin * dt
                swing.free = f
            } else {
                swing.spin += (-34 * sin(swing.angle) - 2.4 * swing.spin) * dt
                swing.angle += swing.spin * dt
                swing.stretch += (-swing.stretch) * min(1, 18 * dt)
            }
        }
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

    /// The plaque on its nail, swinging as it's pushed; off the nail, flying with the swipe and fading.
    private func drawPlaqueMoving(_ p: Plaque, in g: inout GraphicsContext, area: CGRect, theme: WorldTheme, now: Date, fade: Double) {
        let t = since(now) ?? 0
        // laid out once per size (measuring the wrapped lines every frame would be wasteful)
        if laid?.size != area.size { let l = Self.layout(p, in: &g, area: area); laid = (area.size, l.0.offsetBy(dx: -area.minX, dy: -area.minY), l.1, l.2) }
        let card = laid!.card.offsetBy(dx: area.minX, dy: area.minY), lines = laid!.lines, u = laid!.u
        if hung != card {   // canvas coordinates, for the swipe; and its place on screen for VoiceOver and UI tests
            hung = card
            let global = card.offsetBy(dx: origin.x, dy: origin.y)
            DispatchQueue.main.async { [weak self] in self?.onHung?(global) }
        }
        step(to: now, area: area)
        let nail = CGPoint(x: card.midX, y: card.minY - 10 * u)
        let alpha = fade * (tapped == nil ? 1 : 1 - Self.ease(min(1, max(0, (t - 0.35) / 0.6))))
        // the nail stays put (fading once the plaque has gone)
        var c = g
        c.opacity = fade * (tapped == nil ? 1 : 1 - Self.ease(min(1, t / 0.5)))
        c.fill(Path(ellipseIn: CGRect(x: nail.x - 3.5 * u, y: nail.y - 3.5 * u, width: 7 * u, height: 7 * u)), with: .color(Self.brass))
        guard alpha > 0.001 else { return }
        c = g
        c.opacity = alpha
        if let f = swing.free {
            c.translateBy(x: f.centre.x, y: f.centre.y)
            c.rotate(by: .radians(f.angle))
            c.translateBy(x: -card.midX, y: -card.midY)
        } else {
            c.translateBy(x: nail.x, y: nail.y)
            c.rotate(by: .radians(swing.angle + wobble(at: now)))
            c.translateBy(x: -nail.x, y: -nail.y)
            c.translateBy(x: 0, y: swing.stretch)
            // its two strings to the nail (longer as they give)
            var str = Path()
            let top = CGPoint(x: nail.x, y: nail.y - swing.stretch)
            str.move(to: CGPoint(x: card.minX + card.width * 0.22, y: card.minY)); str.addLine(to: top)
            str.addLine(to: CGPoint(x: card.maxX - card.width * 0.22, y: card.minY))
            c.stroke(str, with: .color(Self.soft.opacity(0.55)), lineWidth: 1)
        }
        Self.drawCard(card, lines: lines, u: u, in: &c)
        let nudge = nudgeAmount(at: now)
        if nudge > 0 {
            var n = g
            n.opacity = fade * nudge
            let tt = n.resolve(Text("SWIPE THE SIGN AWAY").font(Self.caps(10 * u)).tracking(2 * u).foregroundColor(Self.soft))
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
    /// Where the plaque hangs on screen (global points), once drawn.
    private(set) var plaqueFrame: CGRect?

    /// Called when a level's board appears.
    func start(level: Int, still: Bool) {
        guard reveal == nil, ArtworkReveal.wanted(level, still: still), let r = ArtworkReveal(level: level) else { return }
        r.begin(); reveal = r; active = true
        r.onHung = { [weak self] f in self?.plaqueFrame = f }
        #if DEBUG
        StallWatch.shared.mark("plaque \(level)")
        #endif
        if let hold = ArtworkReveal.autoHold {   // UI tests
            DispatchQueue.main.asyncAfter(deadline: .now() + hold) { [weak self] in self?.tap() }
        }
    }

    /// VoiceOver's activate and the UI tests: off it comes.
    func tap() { if let r = reveal, r.letGo() { cameOff() } }
    func touchDown(_ p: CGPoint) { reveal?.touchDown(p, at: Date()) }
    func touchMoved(_ p: CGPoint) {
        guard let r = reveal, r.tapped == nil else { return }
        r.touchMoved(p, at: Date())
        if r.tapped != nil { cameOff() }
    }
    func touchUp(_ p: CGPoint) {
        guard let r = reveal, r.tapped == nil else { return }
        r.touchUp(p, at: Date())
        if r.tapped != nil { cameOff() }
    }
    private func cameOff() {
        guard active else { return }
        #if DEBUG
        StallWatch.shared.mark("intro off")
        #endif
        Haptics.shared.play(.light)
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

/// Takes every touch on the screen while the intro is up (nothing else can be touched); a swipe on the plaque moves
/// it, and knocks it off its nail when it goes far enough.
struct IntroTapCatcher: View {
    let intro: Intro
    @State private var down = false
    var body: some View {
        if intro.active, let r = intro.reveal {
            Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { v in
                        if !down { down = true; intro.touchDown(v.startLocation) }
                        if v.translation != .zero { intro.touchMoved(v.location) }
                    }
                    .onEnded { v in down = false; intro.touchUp(v.location) })
                .accessibilityElement()
                .accessibilityLabel(r.spoken)
                .accessibilityHint("Swipe the sign away, or double-tap")
                .accessibilityAction { intro.tap() }
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("reveal")
                .overlay(alignment: .topLeading) {
                    // the plaque's place, for UI tests to swipe it (hidden from VoiceOver: the catcher speaks for it)
                    if let f = intro.plaqueFrame {
                        Color.clear.frame(width: f.width, height: f.height)
                            .offset(x: f.minX, y: f.minY).allowsHitTesting(false)
                            .accessibilityElement().accessibilityIdentifier("plaque")
                    }
                }
        }
    }
}
