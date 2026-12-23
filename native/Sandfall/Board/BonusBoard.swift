import QuartzCore
import SandfallKit
import SwiftUI

/// The bonus tilt level on screen, a port of the web lab's `tiltMode.draw`: steer one pot at a time along a rail
/// under the picture. The game is `TiltBoard`; this draws it and runs its clock (60 Hz steps on the Metal view's
/// display link, animation per frame). (There was a pour bonus level too; Dan removed it on 2026-12-10.)
@MainActor
final class BonusMotion: SandSource, TouchTarget {
    let n: Int
    let board: TiltBoard
    let theme: WorldTheme
    let engine: EngineConstants
    /// Palette colours and their four grain shades.
    let base: [RGBA]
    let shades: [[RGBA]]
    private(set) var pixels: [UInt8]
    private(set) var startPixels: [UInt8] = []
    var sandDirty = true
    let stats = FrameStats()
    var reveal: Double? { nil }

    // tilt's visual state
    struct Shard { var x: Double, y: Double, vx: Double, vy: Double; let r: Double }
    private(set) var shards: [Shard] = []
    /// Tilt: a filled pot tops up to the brim, crouches, then hops up and fades as the slide levels' jars do.
    struct Popping { let x: Double; let c: Int; var fill: Double; var t = 0.0; var popped = false }
    private(set) var popping: [Popping] = []
    static let crouch = 0.12, hop = 0.5
    private(set) var sparks: [BoardMotion.Spark] = []
    private var popStreak = 0, lastPopT = -10.0
    /// Grains the pot took in the last step (draws the stream from the picture into it).
    private(set) var pour = 0
    private var lastGot: (c: Int, got: Int)?
    private(set) var simT = 0.0
    /// Set by the view: the picture's side in points.
    var side = 300.0

    private var acc = 0.0, ticks = 0
    // touch and feedback (N8)
    var touching = false
    /// Tilt: the lean from a finger held left or right of centre (-1...1, 0 = none) and from the phone's sensor.
    private var pointerLean = 0.0
    var sensorLean = 0.0
    private var picking = false, flowAvg = 0.0, finished = 0
    // the level screen (N9)
    let status = LevelStatus()
    var paused = false { didSet { if paused { quiet() } } }
    private var doneT = 0.0
    /// Tilt, after the win: 0...1 as the leftover grains dissolve.
    private var clearT = 0.0
    private var script: [BonusAction] = [], next = 0

    init(level n: Int, autoplay: Bool, data: GameData = .shared) {
        self.n = n
        let level = data.level(n), w = Game.place(of: n).world
        engine = data.engine
        theme = data.theme(level: n)
        let pic = try! PicturePack.world(w, at: Bundle.main.resourceURL!.appendingPathComponent("Pictures")).first { $0.level == n && $0.kind == .bonus }!
        base = pic.palette.map { RGBA(hex: $0) }
        shades = pic.palette.map { GrainShades.shades($0).map { RGBA(hex: $0) } }
        board = TiltBoard(picture: pic, level: n, par: level.bonus?.par ?? 70, engine: engine, seed: UInt32(n + 1))
        pixels = [UInt8](repeating: 0, count: engine.GW * engine.GH * 4)
        if autoplay, let url = Bundle.main.url(forResource: "autoplay", withExtension: "json"),
           let f = try? JSONDecoder().decode(BonusFile.self, from: Data(contentsOf: url)), let s = f.bonus[String(n)] { script = s.actions }
        // tilt: the player picks every pot (a scripted autoplay replays the web's moves, so it keeps the web's way)
        if script.isEmpty { board.picks = true }
        repaint()
        startPixels = pixels
    }

    var gridSize: (w: Int, h: Int) { (engine.GW, engine.GH) }
    var well: RGBA { theme.cv("well") }
    var wellLine: RGBA { theme.cv("wellLine") }
    var sand: Sand { board.sand }
    func colour(_ c: Int) -> RGBA { c >= 0 && c < base.count ? base[c] : RGBA(hex: 0xffffff) }

    /// The web's `drawSandGrid`: grains in their shade (each grain keeps one, as `newGrain` picks it), empty cells
    /// in the tilt well's dark colour, floor cells black.
    func repaint() {
        let s = sand, sh8 = shades.map { $0.map(\.rgba8) }
        let clear = clearT
        pixels.withUnsafeMutableBufferPointer { d in
            for i in 0..<(s.width * s.height) {
                let o = i * 4, id = s.cell[i]
                var c: (UInt8, UInt8, UInt8, UInt8)
                if id >= 0 && (clear <= 0 || Self.fade(id) >= clear) { c = sh8[Int(s.gc[Int(id)])][Int(Self.grainShade(id))] }
                else if s.wall[i] { c = (0, 0, 0, 255) }
                else { c = (24, 20, 44, 255) }
                d[o] = c.0; d[o + 1] = c.1; d[o + 2] = c.2; d[o + 3] = c.3
            }
        }
    }

    /// When a leftover grain dissolves (0...1), fixed per grain.
    static func fade(_ id: Int32) -> Double {
        var h = UInt32(bitPattern: id) &* 2246822519
        h ^= h >> 13; h = h &* 3266489917; h ^= h >> 16
        return Double(h) / 4294967296
    }

    /// `newGrain`'s shade: 15% darkest, 45% dark, 30% light, 10% lightest, fixed per grain (here from its id).
    static func grainShade(_ id: Int32) -> UInt8 {
        var h = UInt32(bitPattern: id) &* 2654435761
        h ^= h >> 15; h = h &* 2246822519; h ^= h >> 13
        let r = Double(h) / 4294967296
        return r < 0.15 ? 0 : r < 0.6 ? 1 : r < 0.9 ? 2 : 3
    }

    // MARK: the clock

    func frame(dt raw: Double) {
        let t0 = CACurrentMediaTime()
        defer { stats.addGame(CACurrentMediaTime() - t0) }
        stats.add(raw)
        stepFocus(min(0.1, raw))
        if paused { return }
        let dt = min(0.1, raw)
        simT += dt
        // the result card comes up once the level ends (after the shards fly, if a pot broke)
        if isDone && !status.won { doneT += dt; if doneT > (isBroke ? 0.7 : 0.85) { status.won = true } }
        // a finished tilt level: the last scraps of sand dissolve away, so the well ends clean
        if isDone && !isBroke && clearT < 1 { clearT = min(1, clearT + dt / 0.6); sandDirty = true }
        acc += dt
        while acc >= engine.STEP {
            acc -= engine.STEP
            act()
            do {
                let b = board
                let wasBroke = b.broke, v0 = b.v, x0 = b.x, left0 = b.queue.count + (b.pot == nil ? 0 : 1), pot0 = b.pot
                if script.isEmpty { b.lean = pointerLean != 0 ? pointerLean : sensorLean }
                if abs(b.lean) > 0.2 && !status.moved { status.moved = true }   // the tip goes once you steer
                b.step()
                // feedback as the web lab gives it: a clink off a bumper, a pop for each pot filled, the pour rumble
                if !b.broke && abs(v0) > 60 && (v0 > 0) != (b.v > 0) && abs(b.x - x0) < abs(v0) * engine.STEP {
                    Sound.shared.clink(); Haptics.shared.play(abs(v0) > TiltBoard.breakSpeed * 0.6 ? .medium : .light)
                }
                let left = b.queue.count + (b.pot == nil ? 0 : 1)
                // a pot filled: it tops up, crouches and hops away (the pop sounds when it hops)
                if left < left0, let p = pot0, !b.broke { popping.append(Popping(x: x0, c: p.c, fill: Double(p.got) / Double(max(1, p.cap)))) }
                if b.broke && !wasBroke { Sound.shared.blocked(); Haptics.shared.play(.warn); Haptics.shared.flow(0) }
                if let p = b.pot {
                    pour = lastGot.map { $0.c == p.c ? max(0, p.got - $0.got) : 0 } ?? 0
                    lastGot = (p.c, p.got)
                } else { pour = 0; lastGot = nil }
                if b.broke && !wasBroke { shatter(b) }
                flowAvg += (Double(pour) - flowAvg) * 0.12
                if !b.broke { Haptics.shared.flow(flowAvg > 0.15 ? min(1, 0.25 + flowAvg / 6) : 0) }
                Sound.shared.pour(b.broke || b.done ? 0 : min(70, flowAvg * 10))
            }
            ticks += 1
            sandDirty = true
        }
        for i in shards.indices { shards[i].x += shards[i].vx * dt; shards[i].y += shards[i].vy * dt; shards[i].vy += 900 * dt }
        popFrame(dt)
    }

    /// Tilt's finished pots: fill to the brim (0.2 s at most), crouch, then pop: a burst, the climbing chime, a tap.
    private func popFrame(_ dt: Double) {
        let P = side, sc = P / Double(engine.GW), ry = P + P * BonusLayout.railH * 0.3, h = P * BonusLayout.railH * 0.4
        for i in popping.indices.reversed() {
            var p = popping[i]
            if p.fill < 1 { p.fill = min(1, p.fill + dt * 5); popping[i] = p; continue }
            p.t += dt
            if !p.popped && p.t >= Self.crouch {
                p.popped = true
                popStreak = simT - lastPopT < 4 ? popStreak + 1 : 0
                lastPopT = simT
                finished += 1
                Sound.shared.pop(min(7, popStreak)); Haptics.shared.play(.medium)
                let mx = p.x * sc, my = ry + 22 - h * 0.6, top = shades[p.c][3]
                for k in 0..<12 {
                    let a = Double.random(in: 0..<(2 * .pi)), v = 60 + Double.random(in: 0..<100)
                    sparks.append(.init(x: mx, y: my, vx: cos(a) * v, vy: sin(a) * v - 80, life: 0.4 + Double.random(in: 0..<0.3), max: 0.7,
                                        col: k % 3 != 0 ? top : RGBA(hex: 0xffe9a8)))
                }
            }
            if p.t > Self.crouch + Self.hop { popping.remove(at: i) } else { popping[i] = p }
        }
        for i in sparks.indices.reversed() {
            sparks[i].life -= dt; sparks[i].vy += 260 * dt; sparks[i].x += sparks[i].vx * dt; sparks[i].y += sparks[i].vy * dt
            if sparks[i].life <= 0 { sparks.remove(at: i) }
        }
    }

    // MARK: touch (the lab's pointer handlers)

    var isDone: Bool { board.done }
    var isBroke: Bool { board.broke }

    /// The line under the board (`status`), without the clock: the game stays calm.
    var statusLine: String {
        let b = board, left = b.queue.count + (b.pot == nil ? 0 : 1)
        if b.pot == nil && !b.done { return "Tap a pot to bring it onto the rail · \(left) pot\(left == 1 ? "" : "s") to go" }
        return "Lean the phone, or hold left or right, to steer · \(left) pot\(left == 1 ? "" : "s") to go"
    }

    func sendBack() { board.sendBack(); Sound.shared.blocked() }

    // MARK: hold to find (N23): hold a waiting pot to see where its colour is

    private var holdT = 0.0, holdSlot: Int?, focusC: Int?, focusOn = false, focusAmt = 0.0
    var focus: (shades: [RGBA], amount: Double)? {
        guard let c = focusC, focusAmt > 0, shades.indices.contains(c) else { return nil }
        return (shades[c], focusAmt)
    }
    private func stepFocus(_ dt: Double) {
        if BoardMotion.holdShot && focusC == nil, let p = board.queue.first { focusC = p.c; focusOn = true }
        if let k = holdSlot, !focusOn {
            holdT += dt
            if holdT >= BoardMotion.HOLD, board.queue.indices.contains(k) {
                focusC = board.queue[k].c; focusOn = true; Haptics.shared.play(.tick)
                SaveStore.shared.update { $0.markSeen("held") }
            }
        }
        focusAmt += ((focusOn ? 1.0 : 0.0) - focusAmt) * min(1, dt * (focusOn ? 9 : 6))
        if !focusOn && focusAmt < 0.01 { focusAmt = 0; focusC = nil }
    }

    func touchDown(_ p: CGPoint) {
        let P = side, b = board
        holdT = 0; focusOn = false; holdSlot = nil
        // the waiting line along the bottom: tap a pot to swap it onto the rail (on the lift; a hold shows its colour)
        let shown = b.queue.count > BonusLayout.perRow ? BonusLayout.perRow - 1 : BonusLayout.perRow
        if let k = BonusLayout.slotIndex(at: p, P: P), k >= 0, k < min(shown, b.queue.count) {
            holdSlot = k; picking = true; return
        }
        picking = false
        pointerLean = max(-1, min(1, (p.x - P / 2) / (P * 0.35)))
    }
    func touchMoved(_ p: CGPoint) {
        let P = side
        if !picking { pointerLean = max(-1, min(1, (p.x - P / 2) / (P * 0.35))) }
    }
    func touchUp() {
        pointerLean = 0; picking = false
        let held = focusOn
        focusOn = false
        if let k = holdSlot {
            holdSlot = nil
            if !held, k < board.queue.count { board.swapIn(k); Sound.shared.clink(); Haptics.shared.play(.light) }
        }
    }
    func quiet() { Haptics.shared.flow(0); Sound.shared.pour(0) }

    private func shatter(_ b: TiltBoard) {
        let P = side, px = b.x * P / Double(engine.GW), py = P + P * BonusLayout.railH * 0.25
        shards = (0..<16).map { _ in Shard(x: px, y: py, vx: (Double.random(in: 0..<1) - 0.5) * 420, vy: -150 - Double.random(in: 0..<260), r: Double.random(in: 0..<6)) }
    }

    /// Debug autoplay: the golden bonus script (tools/export/bonus.js) for the sample levels.
    private func act() {
        while next < script.count && script[next].t <= ticks {
            let e = script[next]; next += 1
            if let v = e.lean { board.lean = v }
            if let k = e.swap { board.swapIn(k) }
            if e.sendBack != nil { board.sendBack() }
        }
    }

    struct BonusAction: Decodable {
        let t: Int
        let lean: Double?, swap: Int?, sendBack: Int?
    }
    struct BonusFile: Decodable { struct Level: Decodable { let actions: [BonusAction] }; let bonus: [String: Level] }
}

/// The lab's layout (`sizeLab`): a square picture as wide as the room allows (at most 720 in the web; on iPad up to `BoardScene.maxBoard`), with the tilt rail and
/// the line of pots under it in a band RAIL_H of the picture's height.
struct BonusLayout: Equatable {
    static let railH = 0.3
    /// Tilt: the row of waiting pots under the rail, big enough to tap easily.
    static let rowH = 0.24, perRow = 6
    let P: Double, W: Double, H: Double
    init(availW: Double, availH: Double) {
        let tall = 1 + Self.railH + Self.rowH
        P = max(200, min(availW, BoardScene.maxBoard, availH / tall).rounded(.down))
        W = P; H = P * tall
    }
    /// Tilt: where the k-th waiting pot sits (jar body), in a row of `perRow` slots under the rail.
    static func slot(_ k: Int, P: Double) -> CGRect {
        let top = P * (1 + railH), sw = P / Double(perRow), w = sw * 0.66, h = P * rowH * 0.58
        return CGRect(x: Double(k) * sw + (sw - w) / 2, y: top + P * rowH * 0.3, width: w, height: h)
    }
    static func slotIndex(at p: CGPoint, P: Double) -> Int? {
        guard p.y >= P * (1 + railH) - 6 else { return nil }
        return Int((p.x / (P / Double(perRow))).rounded(.down))
    }
}

/// The bonus board's vector parts, over the Metal sand (`tiltMode.draw`).
@MainActor
struct BonusChrome {
    let m: BonusMotion
    let L: BonusLayout

    private func cv(_ k: String) -> Color { m.theme.cv(k).color }
    private var labFont: Font {
        if let ps = Fonts.postscript(family: "Jost", weight: 600) { return .custom(ps, fixedSize: 11) }
        return .system(size: 11, weight: .semibold)
    }

    func draw(_ g: inout GraphicsContext) {
        drawTilt(&g, m.board)
    }

    private func drawTilt(_ g: inout GraphicsContext, _ b: TiltBoard) {
        let P = L.P, H = L.H, sc = P / Double(m.engine.GW), ry = P + P * BonusLayout.railH * 0.3, ink = cv("ink")
        // rail with bumpers at the ends
        g.fill(rr(4, ry + 22, P - 8, 5, 2.5), with: .color(ink))
        g.fill(rr(0, ry - 6, 7, 34, 3.5), with: .color(ink))
        g.fill(rr(P - 7, ry - 6, 7, 34, 3.5), with: .color(ink))
        let w = TiltBoard.potWidth * sc, h = P * BonusLayout.railH * 0.4
        // finished pots: crouch, then hop up and fade (drawn under the next pot)
        for p in m.popping {
            g.drawLayer { l in
                l.translateBy(x: p.x * sc, y: ry + 22)
                if p.t < BonusMotion.crouch {
                    let a = sin(p.t / BonusMotion.crouch * .pi / 2)
                    l.scaleBy(x: 1 + 0.12 * a, y: 1 - 0.15 * a)
                } else {
                    let u = min(1, (p.t - BonusMotion.crouch) / BonusMotion.hop)
                    l.opacity = 1 - u
                    l.translateBy(x: 0, y: -(1 - pow(1 - u, 3)) * h * 1.1)
                    l.scaleBy(x: (1 + u * 0.12) * (1 - 0.06 * (1 - u)), y: (1 + u * 0.12) * (1 + 0.1 * (1 - u)))
                }
                drawPot(&l, w: w, h: h, col: m.colour(p.c), fill: p.fill, risk: 0, ink: ink)
            }
        }
        for s in m.sparks {
            g.fill(Path(CGRect(x: s.x - 1.5, y: s.y - 1.5, width: 3, height: 3)), with: .color(s.col.opacity(max(0, s.life / s.max)).color))
        }
        if let pot = b.pot, !b.broke {
            let px = b.x * sc, col = m.colour(pot.c)
            let risk = min(1, abs(b.v) / TiltBoard.breakSpeed)
            g.drawLayer { l in
                l.translateBy(x: px, y: ry + 22)
                drawPot(&l, w: w, h: h, col: col, fill: Double(pot.got) / Double(pot.cap), risk: risk, ink: ink)
            }
            // the pour stream from the picture into the pot
            if m.pour > 0 {
                var stream = Path()
                for _ in 0..<10 {
                    stream.addRect(CGRect(x: px - TiltBoard.potMouth * sc / 2 + Double.random(in: 0..<1) * TiltBoard.potMouth * sc,
                                          y: P + Double.random(in: 0..<1) * (ry - P - h + 18), width: 2, height: 3))
                }
                g.fill(stream, with: .color(col.color))
            }
        }
        for s in m.shards { g.fill(Path(CGRect(x: s.x, y: s.y, width: 4 + s.r, height: 3 + s.r / 2)), with: .color(Color(.sRGB, red: 0xb8 / 255, green: 0x65 / 255, blue: 0x3a / 255))) }
        // the pots still to come, in a row under the rail; tap one to bring it on
        let shown = b.queue.count > BonusLayout.perRow ? BonusLayout.perRow - 1 : BonusLayout.perRow
        if b.pot == nil && !b.done && !b.queue.isEmpty {
            g.draw(Text("TAP A POT TO BRING IT ON").font(labFont).foregroundStyle(cv("text")), at: CGPoint(x: P / 2, y: ry - 14), anchor: .bottom)
        }
        for (k, p) in b.queue.prefix(shown).enumerated() {
            let r = BonusLayout.slot(k, P: P), col = m.colour(p.c)
            let body = Self.jar(r.minX, r.minY, r.width, r.height)
            g.fill(body, with: .color(tint(col)))
            g.drawLayer { s in
                s.clip(to: body)
                let f = Double(p.got) / Double(p.cap)
                s.fill(Path(CGRect(x: r.minX - 2, y: r.minY + r.height * (1 - f), width: r.width + 4, height: r.height * f)), with: .color(col.color))
            }
            // the colour it drinks, as a band across its middle, so an empty pot still shows it
            g.fill(Path(CGRect(x: r.minX + 3, y: r.midY - r.height * 0.12, width: r.width - 6, height: r.height * 0.24)), with: .color(col.color.opacity(p.got > 0 ? 0 : 0.55)))
            g.stroke(body, with: .color(ink), lineWidth: 2)
            let lid = rr(r.minX + r.width * 0.12, r.minY - 8, r.width * 0.76, 9, 3.5)
            g.fill(lid, with: .color(col.color)); g.stroke(lid, with: .color(ink), lineWidth: 1.5)
        }
        if b.queue.count > shown {
            let r = BonusLayout.slot(shown, P: P)
            g.draw(Text("+\(b.queue.count - shown)").font(.system(size: 17, weight: .semibold)).foregroundStyle(ink), at: CGPoint(x: r.midX, y: r.midY))
        }
    }

    /// The tilt pot, its base at the origin: tinted glass, the sand to `fill`, a highlight, the outline (red near
    /// breaking speed) and its lid in its own colour.
    private func drawPot(_ l: inout GraphicsContext, w: Double, h: Double, col: RGBA, fill f: Double, risk: Double, ink: Color) {
        let body = Self.jar(-w / 2, -h, w, h)
        // speed warning: the pot glows red as it gets close to breaking speed
        if risk > 0.55 {
            l.drawLayer { s in
                s.addFilter(.shadow(color: Color(.sRGB, red: 1, green: 80 / 255, blue: 80 / 255, opacity: (risk - 0.55) * 2), radius: 9))
                s.fill(body, with: .color(self.tint(col)))
            }
        } else { l.fill(body, with: .color(tint(col))) }
        l.drawLayer { s in
            s.clip(to: body)
            s.fill(Path(CGRect(x: -w, y: -h * f, width: w * 2, height: h * f)), with: .color(col.color))
            s.fill(rr(-w * 0.36, -h * 0.75, max(2, w * 0.08), h * 0.5, 2), with: .color(.white.opacity(0.5)))
        }
        l.stroke(body, with: .color(risk > 0.8 ? Color(.sRGB, red: 0xe0 / 255, green: 0x47 / 255, blue: 0x3a / 255) : ink), lineWidth: 2)
        let lid = rr(-w * 0.4, -h - 7, w * 0.8, 8, 3)
        l.fill(lid, with: .color(col.color)); l.stroke(lid, with: .color(ink), lineWidth: 1.6)
    }

    /// `labTint`: the theme's paper with a fifth of the colour.
    private func tint(_ c: RGBA) -> Color { m.theme.cv("paper").mixed(with: c, 0.2).color }

    /// `labJarShape`: a rounded box with quadratic corners.
    nonisolated static func jar(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
        let r = min(w, h) * 0.22
        var p = Path()
        p.move(to: CGPoint(x: x + r, y: y)); p.addLine(to: CGPoint(x: x + w - r, y: y))
        p.addQuadCurve(to: CGPoint(x: x + w, y: y + r), control: CGPoint(x: x + w, y: y))
        p.addLine(to: CGPoint(x: x + w, y: y + h - r))
        p.addQuadCurve(to: CGPoint(x: x + w - r, y: y + h), control: CGPoint(x: x + w, y: y + h))
        p.addLine(to: CGPoint(x: x + r, y: y + h))
        p.addQuadCurve(to: CGPoint(x: x, y: y + h - r), control: CGPoint(x: x, y: y + h))
        p.addLine(to: CGPoint(x: x, y: y + r))
        p.addQuadCurve(to: CGPoint(x: x + r, y: y), control: CGPoint(x: x, y: y))
        p.closeSubpath()
        return p
    }
    private func rr(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: max(0, min(r, w / 2, h / 2)), style: .circular)
    }
}

/// A bonus level's board: the Metal sand (no frame, as the web lab draws it) with the chrome over it, centred in
/// its room with space kept below for N9's tool bar.
struct BonusBoardView: View {
    let motion: BonusMotion
    var still = false
    /// The plaque and the artwork first (M8, N20): owned by the level screen, drawn here over the picture.
    var intro: Intro? = nil
    /// Room under the board for N9's one row of buttons (Send back, Restart).
    static let toolsHeight = 76.0

    var body: some View {
        GeometryReader { geo in
            let tools = Self.toolsHeight
            let L = BonusLayout(availW: geo.size.width - 32, availH: geo.size.height - tools)
            let _ = { motion.side = L.P }()
            let chrome = BonusChrome(m: motion, L: L)
            ZStack(alignment: .topLeading) {
                SandView(motion: motion, side: L.P, still: still)
                    .frame(width: L.P, height: L.P)
                TimelineView(.animation(paused: still)) { tl in
                    Canvas { g, _ in
                        _ = tl.date
                        let t0 = CACurrentMediaTime()
                        chrome.draw(&g)
                        motion.stats.addDraw(CACurrentMediaTime() - t0)
                    }
                }
                .allowsHitTesting(false)
                if let r = intro?.reveal, intro?.active == true {
                    TimelineView(.animation(paused: still)) { tl in
                        // as on the other levels (N20d): the painting over the sand, the plaque where the rail and
                        // the waiting pots will be
                        Canvas { g, _ in r.draw(&g, pic: CGRect(x: 0, y: 0, width: L.P, height: L.P),
                                                below: CGRect(x: 0, y: L.P + 4, width: L.W, height: max(60, L.H - L.P - 4)),
                                                theme: motion.theme, now: tl.date) }
                    }
                    // where the canvas is on screen: the full-screen catcher's swipe is mapped onto the plaque (N23)
                    .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { r.origin = $0 }
                    .allowsHitTesting(false)
                }
            }
            .frame(width: L.W, height: L.H, alignment: .topLeading)
            .contentShape(Rectangle())
            .gesture(BoardTouch.gesture(motion), including: still ? .none : .all)
            .onAppear { intro?.start(level: motion.n, still: still) }
            .onChange(of: motion.status.moved) { _, m in if m { ArtworkReveal.seen.insert(motion.n) } }
            .position(x: geo.size.width / 2, y: (geo.size.height - tools) / 2)
            .onAppear { if !still { Motion.shared.start { [weak motion] deg in motion?.sensorLean = Motion.lean(degrees: deg) } } }
            .onDisappear { Motion.shared.stop() }
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("board")
            .accessibilityLabel("Bonus board")
        }
    }
}

