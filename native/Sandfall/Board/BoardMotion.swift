import CoreGraphics
import Foundation
import Observation
import QuartzCore
import SandfallKit

/// The board in motion: runs the game at a fixed 60 steps a second and everything you see between steps at the
/// display's rate (120 Hz on ProMotion). Ports the visual half of the web's `tick` and its `EV` handlers: jars
/// gliding to their places, riding the belt, squashing when they land and wobbling while they fill; grains flying
/// from the picture into the jars; full jars crouching, hopping and fading; the finish topping every jar up and
/// bringing the picture back. Nothing here changes the game.
@MainActor
final class BoardMotion: SandSource, TouchTarget {
    let scene: BoardScene
    var board: Board { scene.board }
    private var e: EngineConstants { scene.engine }
    /// The layout the view drew last; a new one snaps everything into place.
    private(set) var L: BoardLayout?
    func use(_ l: BoardLayout) { if L != l { L = l; snapAll() } }

    /// One jar's drawn state (the web keeps these fields on the jar itself).
    final class Look {
        var px = 0.0, py = 0.0, fade = 1.0, bump = 0.0, pourA = 0.0
        var acc = 0, inflight = 0
        /// At the finish a jar tops up to the brim before it hops away; until then it shows `got`.
        var shownGot: Double?
        let id: Int
        init(id: Int) { self.id = id }
    }
    struct Particle { var w: Int; var x0: Double; var y0: Double; let jar: PlayJar; var t: Double; var d: Double; let col: RGBA }
    struct Completing { let jar: PlayJar; var t = 0.0; var popped = false; var fillTo: Double?; var rate = 0.0 }
    struct Spark { var x: Double, y: Double, vx: Double, vy: Double, life: Double; let max: Double; let col: RGBA }
    struct PieceAt { var r: Double, c: Double }

    private(set) var looks: [ObjectIdentifier: Look] = [:]
    private(set) var pieceAt: [ObjectIdentifier: PieceAt] = [:]
    private(set) var particles: [Particle] = []
    private(set) var completing: [Completing] = []
    private(set) var sparks: [Spark] = []
    /// Seconds of game time; the belt treads and the "Move a pot" pill run on it.
    private(set) var simT = 0.0
    private(set) var railPhase = 0.0
    /// The finished picture fading back in: seconds since it started.
    private(set) var reveal: Double?
    private var endTimer = 0.0, hitstop = 0.0, acc = 0.0
    // touch and feedback (N8)
    private(set) var drag: TrayDrag?
    private var dragStart = CGPoint.zero, dragCell: (Int, Int)?, bumped = false
    /// A piece that was let go: it squashes and clinks when it lands.
    private var landing: PlayPiece?
    /// A held-back piece shakes for 0.2 s; the belt flashes red for 0.45 s when it's full.
    private(set) var nudge: (piece: PlayPiece, t: Double)?
    private(set) var railFlash = 0.0
    private(set) var pieceBump: [ObjectIdentifier: Double] = [:]
    private var pulls = 0, pourAvg = 0.0, streak = 0, lastPopT = -10.0
    // the level screen (N9)
    let status = LevelStatus()
    /// While the pause sheet (or anything over the board) is up, nothing moves.
    var paused = false { didSet { if paused { quiet() } } }
    /// First level of its kind: point at a good move (`computeHint`) until the player makes one.
    var hintOn = false
    private(set) var hint: BoardHint?
    private var hintIdle = 0.0, hintRecalc = 0.0
    private var autoplay: Autoplay?
    /// Set when the sand changed since the Metal view last uploaded it.
    var sandDirty = true
    let stats = FrameStats()
    /// Snapshots of the sand for the keepsake video (N14).
    let keepsake = KeepsakeRecorder()

    static let PW = 8, BUMP = 0.3, HOP_CROUCH = 0.12

    init(scene: BoardScene, autoplay: Bool = false) {
        self.scene = scene
        if autoplay { self.autoplay = Autoplay(level: scene.n) }
        hook()
        keepsake.record(scene, force: true)
    }

    func look(_ j: PlayJar) -> Look {
        let k = ObjectIdentifier(j)
        if let l = looks[k] { return l }
        let l = Look(id: j.index); looks[k] = l
        return l
    }
    func drawnPiece(_ p: PlayPiece) -> PieceAt { pieceAt[ObjectIdentifier(p)] ?? PieceAt(r: p.r, c: p.c) }

    // MARK: SandSource

    var gridSize: (w: Int, h: Int) { (e.GW, e.GH) }
    var pixels: [UInt8] { scene.pixels }
    var startPixels: [UInt8] { scene.startPixels }
    func repaint() { scene.paint() }
    var well: RGBA { scene.theme.cv("well") }
    var wellLine: RGBA { scene.theme.cv("wellLine") }

    // MARK: the clock

    /// Advance by one display frame of `dt` seconds (from the Metal view's draw).
    func frame(dt raw: Double) {
        let t0 = CACurrentMediaTime()
        defer { stats.addGame(CACurrentMediaTime() - t0) }
        stats.add(raw)
        if paused { return }
        let dt = min(0.1, raw)
        stepFocus(dt)
        if hitstop > 0 { hitstop -= dt } else { acc += dt }
        while acc >= e.STEP {
            autoplay?.act(on: board)
            let wasSnapping = !board.snapping.isEmpty
            pulls = 0
            board.tick()
            acc -= e.STEP
            sandDirty = true
            if !status.won { keepsake.record(scene) }
            // the pouring hiss and rumble follow the pour (the web's pourAvg)
            pourAvg += (Double(pulls) - pourAvg) * 0.2
            Sound.shared.pour(pourAvg)
            Haptics.shared.flow(min(1, pourAvg / 70))
            // the piece you let go of lands: a squash, a clink and a tap
            if wasSnapping && board.snapping.isEmpty, let p = landing {
                if board.pieces.contains(where: { $0 === p }) {
                    if let j = p.jar { look(j).bump = Self.BUMP } else { pieceBump[ObjectIdentifier(p)] = Self.BUMP }
                    Sound.shared.clink(); Haptics.shared.play(.light)
                }
                landing = nil
            }
            if let a = autoplay, a.fastForward(board, idle: particles.isEmpty && completing.isEmpty) { sandDirty = true }
        }
        visuals(dt)
        // hints, and what the screen around the board shows
        if hintOn && drag == nil && !board.finishing {
            hintIdle += dt
            if hintIdle >= 0.8 { hintRecalc -= dt; if hint == nil || hintRecalc <= 0 { hint = board.hint(); hintRecalc = 2 } }
        } else { hint = nil }
        let undo = !board.history.isEmpty && !board.finishing
        if status.canUndo != undo { status.canUndo = undo }
        if !status.won, let r = reveal, r > 1.2 { status.won = true }
    }

    /// The player did something: hints and tips step aside.
    private func noteAction() {
        hintOn = false; hint = nil
        if !status.moved { status.moved = true }
    }

    /// Undo the last jar sent or piece moved (the web's `undo`): everything drawn snaps to the restored state.
    func undo() {
        guard board.undo() else { return }
        drag = nil; landing = nil; nudge = nil
        particles = []; completing = []; sparks = []
        for (_, l) in looks { l.inflight = 0; l.acc = 0; l.shownGot = nil; l.bump = 0; l.pourA = 0 }
        pieceAt = [:]
        snapAll()
        sandDirty = true
        Sound.shared.tick(); Haptics.shared.play(.light)
    }

    // MARK: the web's EV handlers

    private func hook() {
        board.events.pulled = { [unowned self] j, g in pulls += 1; onPull(j, g) }
        board.events.swept = { [unowned self] j, g in
            guard let L else { return }
            let s = board.sand, lk = look(j)
            particles.append(Particle(w: 1, x0: L.picX + (Double(s.gx[Int(g)]) + 0.5) * L.gs, y0: L.picY + (Double(s.gy[Int(g)]) + 0.5) * L.gs,
                                      jar: j, t: -Double.random(in: 0..<0.3), d: 0.35 + Double.random(in: 0..<0.25), col: grainColour(g)))
            lk.inflight += 1
        }
        board.events.done = { [unowned self] j in completing.append(Completing(jar: j)) }
        board.events.wrapped = { [unowned self] j in
            guard let L else { return }
            let lk = look(j); lk.fade = 0; lk.px = L.beltX(j.x)
        }
        board.events.boarded = { [unowned self] j in look(j).bump = Self.BUMP }
        board.events.sentBack = { [unowned self] j in look(j).fade = 1 }
        board.events.finishing = { [unowned self] live, sand in startFinish(live, sand) }
    }

    private func grainColour(_ g: Int32) -> RGBA {
        let s = board.sand, c = Int(s.gc[Int(g)])
        return scene.shades[c][Int(scene.grainShade[Int(g)])]
    }

    /// The web's `onPull`: grains fly to the jar in clumps of PW.
    private func onPull(_ j: PlayJar, _ g: Int32) {
        guard let L else { return }
        let lk = look(j)
        lk.pourA = min(1, lk.pourA + 0.12)
        lk.acc += 1
        if lk.acc < Self.PW && j.got < j.cap { return }
        let w = lk.acc; lk.acc = 0
        let s = board.sand
        let x0 = L.picX + (Double(s.gx[Int(g)]) + 0.5) * L.gs, y0 = L.picY + (Double(s.gy[Int(g)]) + 0.5) * L.gs
        let fall = max(10, (lk.py + 2) - y0)
        particles.append(Particle(w: w, x0: x0, y0: y0, jar: j, t: 0, d: max(0.1, (2 * fall / (5200 * L.W / 400)).squareRoot()), col: grainColour(g)))
        lk.inflight += w
    }

    /// The web's `startFinish`: the last of the sand pours into the jars still in play, which top up and pop.
    private func startFinish(_ live: [PlayJar], _ sand: Sand) {
        guard let L else { return }
        var byColour: [Int: [PlayJar]] = [:]
        for j in live where j.c >= 0 { byColour[j.c, default: []].append(j) }
        var n: [ObjectIdentifier: Int] = [:]
        for i in 0..<sand.cell.count {
            let g = sand.cell[i]
            if g < 0 { continue }
            let x = i % sand.width, y = i / sand.width
            let x0 = L.picX + (Double(x) + 0.5) * L.gs, y0 = L.picY + (Double(y) + 0.5) * L.gs
            if let js = byColour[Int(sand.gc[Int(g)])], !js.isEmpty {
                let j = js[(x * 7 + y) % js.count], k = ObjectIdentifier(j), c = (n[k] ?? 0) + 1
                if c < Self.PW { n[k] = c; continue }
                n[k] = 0
                let lk = look(j), fall = max(10, (lk.py + 2) - y0)
                particles.append(Particle(w: c, x0: x0, y0: y0, jar: j, t: -Double.random(in: 0..<0.35),
                                          d: max(0.12, (2 * fall / (5200 * L.W / 400)).squareRoot()), col: grainColour(g)))
                lk.inflight += c
            } else if Double.random(in: 0..<1) < 0.03 {
                burst(x0, y0, RGBA(hex: 0xffe9a8), 1)
            }
        }
        for j in live {
            look(j).shownGot = Double(j.got)
            completing.append(Completing(jar: j, fillTo: Double(j.c >= 0 ? j.cap : j.got), rate: max(1, Double(j.cap - j.got) / 0.55)))
        }
        endTimer = 0
    }

    private func burst(_ x: Double, _ y: Double, _ col: RGBA, _ n: Int) {
        for _ in 0..<n * 4 {
            let a = Double.random(in: 0..<(2 * .pi)), v = 40 + Double.random(in: 0..<80)
            sparks.append(Spark(x: x, y: y, vx: cos(a) * v, vy: sin(a) * v - 40, life: 0.4, max: 0.5, col: col))
        }
    }

    // MARK: per frame (the visual half of the web's tick)

    private func visuals(_ dt: Double) {
        guard let L else { return }
        simT += dt; railPhase += dt
        railFlash = max(0, railFlash - dt)
        if let n = nudge { nudge = n.t - dt > 0 ? (n.piece, n.t - dt) : nil }
        for (k, v) in pieceBump { pieceBump[k] = v - dt > 0 ? v - dt : nil }
        if let r = reveal { reveal = r + dt }
        for (_, l) in looks {
            if l.bump > 0 { l.bump = max(0, l.bump - dt) }
            if l.pourA > 0 { l.pourA = max(0, l.pourA - dt * 1.6) }
        }
        // jars glide to their places
        let k = min(1, dt * 13)
        func ease(_ l: Look, _ tx: Double, _ ty: Double) { l.px += (tx - l.px) * k; l.py += (ty - l.py) * k }
        for (qi, q) in board.queues.enumerated() {
            for (r, j) in q.enumerated() { let s = L.queueSpot(line: qi, row: r); ease(look(j), s.x, s.y) }
        }
        for (i, j) in board.pending.enumerated() { ease(look(j), L.beltX(e.ENTRY) + Double(i) * 6, L.slotTop - Double(i) * 6) }
        for j in board.belt {
            let l = look(j), tx = L.beltX(j.x), ty = L.slotTop
            // ride the belt exactly once caught up, so jars move in lockstep
            if abs(tx - l.px) < 1.5 && abs(ty - l.py) < 1.5 { l.px = tx; l.py = ty }
            else { l.px += e.SPEED * L.gs * dt; ease(l, tx, ty) }
            l.fade = min(1, l.fade + dt * 3.5)
        }
        // tray pieces: the drawn position trails the real one a little (and so animates any jump)
        for p in board.pieces {
            let sn = drag != nil ? 1 : min(1, dt * 20)
            let key = ObjectIdentifier(p)
            var at = pieceAt[key] ?? PieceAt(r: p.r, c: p.c)
            at.r += (p.r - at.r) * sn; at.c += (p.c - at.c) * sn
            pieceAt[key] = at
            placeJar(p, at, L)
        }
        // grains in flight
        for i in particles.indices.reversed() {
            particles[i].t += dt
            if particles[i].t >= particles[i].d { look(particles[i].jar).inflight -= particles[i].w; particles.remove(at: i) }
        }
        // finished jars crouch, then hop up and away
        for i in completing.indices.reversed() {
            var c = completing[i]
            let l = look(c.jar)
            if let to = c.fillTo, (l.shownGot ?? 0) < to {
                l.shownGot = min(to, (l.shownGot ?? 0) + c.rate * dt); l.pourA = 1; completing[i] = c; continue
            }
            if l.inflight > 0 { continue }
            c.t += dt
            if !c.popped && c.t >= Self.HOP_CROUCH {
                c.popped = true
                let mx = l.px, my = l.py + L.jh * 0.1
                for k in 0..<10 {
                    let a = Double.random(in: 0..<(2 * .pi)), v = 50 + Double.random(in: 0..<90)
                    sparks.append(Spark(x: mx, y: my, vx: cos(a) * v, vy: sin(a) * v - 70, life: 0.4 + Double.random(in: 0..<0.3), max: 0.7,
                                        col: k % 3 != 0 ? scene.topShade(c.jar.c) : RGBA(hex: 0xffe9a8)))
                }
                if !board.finishing {
                    hitstop = 0.035
                    streak = simT - lastPopT < 2.5 ? streak + 1 : 0
                    lastPopT = simT
                    Sound.shared.pop(streak); Haptics.shared.play(.medium)
                }
            }
            if c.t > Self.HOP_CROUCH + 0.5 { completing.remove(at: i) } else { completing[i] = c }
        }
        for i in sparks.indices.reversed() {
            sparks[i].life -= dt; sparks[i].vy += 260 * dt; sparks[i].x += sparks[i].vx * dt; sparks[i].y += sparks[i].vy * dt
            if sparks[i].life <= 0 { sparks.remove(at: i) }
        }
        // the finished picture fades back in whole once everything has landed
        if board.finishing && completing.isEmpty && particles.isEmpty {
            endTimer += dt
            if reveal == nil && endTimer > 0.15 { reveal = 0; Sound.shared.win(); Haptics.shared.play(.success) }
        }
    }

    private func placeJar(_ p: PlayPiece, _ at: PieceAt, _ L: BoardLayout) {
        guard let j = p.jar else { return }
        let l = look(j)
        if p.isShape { l.px = L.picX + (at.c + 0.5) * L.cellW; l.py = L.gridTop + at.r * L.rowH + 4 }
        else { let s = L.trayJarSpot(r: at.r, c: at.c, type: j.type, engine: e); l.px = s.x; l.py = s.y }
    }

    // MARK: hold to find (N23, Dan 2026-12-23)

    /// Press and hold a jar (belt) or a pot/piece (slide, blocks) this long, still, and the rest of the picture dims
    /// while that colour glows where it is in the sand; let go and it fades back. A tap still does what it did.
    static let HOLD = 0.38
    private var holdT = 0.0, holdLine: Int?, focusC: Int?, focusOn = false, focusAmt = 0.0
    /// What's lit, for the sand view.
    var focus: (shades: [RGBA], amount: Double)? {
        guard let c = focusC, focusAmt > 0, scene.shades.indices.contains(c) else { return nil }
        return (scene.shades[c], focusAmt)
    }
    /// The colour index a finger is holding, if any.
    private var heldColour: Int? {
        if let q = holdLine, board.queues.indices.contains(q), let j = board.queues[q].first { return j.c }
        if let d = drag, !d.moved { return d.piece.jar?.c }
        return nil
    }
    /// Screenshots: `-holdShot` lights the first jar's (or pot's) colour as if held.
    static let holdShot = SandfallApp.args.contains("-holdShot")
    private func stepFocus(_ dt: Double) {
        if Self.holdShot && focusC == nil {
            focusC = board.queues.first?.first?.c ?? board.pieces.compactMap(\.jar).first?.c; focusOn = focusC != nil
        }
        if touching && !focusOn {
            holdT += dt
            if holdT >= Self.HOLD, let c = heldColour {
                focusC = c; focusOn = true; Haptics.shared.play(.tick)
                if !SaveStore.shared.progress.hasSeen("held") { SaveStore.shared.update { $0.markSeen("held") } }
            }
        }
        let target = focusOn ? 1.0 : 0.0
        focusAmt += (target - focusAmt) * min(1, dt * (focusOn ? 9 : 6))
        if !focusOn && focusAmt < 0.01 { focusAmt = 0; focusC = nil }
    }

    // MARK: touch (the web's pointer handlers)

    var touching = false

    /// A finger came down at p (board points).
    func touchDown(_ p: CGPoint) {
        guard let L, !board.finishing else { return }
        hover = nil
        holdT = 0; focusOn = false; holdLine = nil
        if board.level.mode == .belt {
            // the jar goes onto the belt when the finger lifts (a hold shows its colour instead, N23)
            holdLine = lineAt(p, L)
            return
        }
        if p.y < L.picY + L.P + 4 { return }
        guard let piece = pieceAt(p, L) else { return }
        if !board.snapping.isEmpty { board.finishSnap() }
        board.releaseSand()
        drag = TrayDrag(board: board, piece: piece, cellW: L.cellW, rowH: L.rowH)
        dragStart = p; dragCell = nil; bumped = false
    }

    func touchMoved(_ p: CGPoint) {
        guard let d = drag else { return }
        if !board.pieces.contains(where: { $0 === d.piece }) { drag = nil; return }
        let blocked = d.move(dx: p.x - dragStart.x, dy: p.y - dragStart.y)
        if d.moved { noteAction() }
        let cell = (Int(d.piece.r.rounded()), Int(d.piece.c.rounded()))
        if let c = dragCell, c != cell { Haptics.shared.play(.tick) }
        dragCell = cell
        if blocked && !bumped { bumped = true; nudge = (d.piece, 0.2); Sound.shared.blocked(); Haptics.shared.play(.warn) }
        if !blocked { bumped = false }
    }

    func touchUp() {
        let held = focusOn
        focusOn = false
        if let q = holdLine {
            holdLine = nil
            guard !held, !board.finishing else { return }
            if board.place(q) { Sound.shared.clink(); Haptics.shared.play(.light); noteAction() }
            else { railFlash = 0.45; Sound.shared.blocked(); Haptics.shared.play(.warn) }
            return
        }
        guard let d = drag else { return }
        if d.moved && board.pieces.contains(where: { $0 === d.piece }) { landing = d.piece }
        d.end()
        drag = nil
    }

    /// The line whose front jar is under a point (belt levels).
    private func lineAt(_ p: CGPoint, _ L: BoardLayout) -> Int? {
        for q in board.queues.indices where !board.queues[q].isEmpty {
            let j = board.queues[q][0], w = L.jarBox(j.type, engine: e).w
            if abs(p.x - L.qX(q)) <= max(L.jw * 0.65, w / 2 + 4) && p.y >= L.qTop - 8 && p.y <= L.qTop + L.jh + 8 { return q }
        }
        return nil
    }

    // MARK: pointer (iPad trackpad and mouse, N15)

    enum Hover: Equatable {
        case line(Int)
        case piece(ObjectIdentifier)
    }
    /// What the pointer is over and could be tapped or dragged: outlined softly by the chrome.
    private(set) var hover: Hover?

    func hover(at p: CGPoint?) {
        guard let p, let L, drag == nil, !touching, !board.finishing, !status.won else { hover = nil; return }
        if board.level.mode == .belt {
            hover = lineAt(p, L).map { .line($0) }
        } else if p.y >= L.picY + L.P + 4, let q = pieceAt(p, L) {
            hover = .piece(ObjectIdentifier(q))
        } else { hover = nil }
    }

    /// The piece under a point, or the nearest one within a third of a cell (`pieceAt`).
    private func pieceAt(_ p: CGPoint, _ L: BoardLayout) -> PlayPiece? {
        let fx = (p.x - L.picX) / L.cellW, fy = (p.y - L.gridTop) / L.rowH
        var best: PlayPiece?, bd = 0.34
        for q in board.pieces { for cell in q.cells {
            let c0 = q.c + Double(cell[1]), r0 = q.r + Double(cell[0])
            let d = max(max(c0 - fx, 0, fx - (c0 + 1)), max(r0 - fy, 0, fy - (r0 + 1)))
            if d < bd { bd = d; best = q }
        } }
        return best
    }

    /// Going to the background: the hiss and rumble stop.
    func quiet() { Sound.shared.pour(0); Haptics.shared.flow(0) }

    /// Everything jumps to where it belongs (a new layout, or the start).
    private func snapAll() {
        guard let L else { return }
        for (qi, q) in board.queues.enumerated() { for (r, j) in q.enumerated() { let s = L.queueSpot(line: qi, row: r); let l = look(j); l.px = s.x; l.py = s.y } }
        for (i, j) in board.pending.enumerated() { let l = look(j); l.px = L.beltX(e.ENTRY) + Double(i) * 6; l.py = L.slotTop - Double(i) * 6 }
        for j in board.belt { let l = look(j); l.px = L.beltX(j.x); l.py = L.slotTop }
        for p in board.pieces { let at = PieceAt(r: p.r, c: p.c); pieceAt[ObjectIdentifier(p)] = at; placeJar(p, at, L) }
    }

    /// How full a jar looks: what it holds minus the grains still flying to it.
    func shownFraction(_ j: PlayJar) -> Double {
        let l = look(j)
        return max(0, min(1, ((l.shownGot ?? Double(j.got)) - Double(l.inflight)) / Double(j.cap)))
    }
}

/// What the screen around a board needs to know, observed by SwiftUI (the board itself redraws on its own clock).
@MainActor @Observable
final class LevelStatus {
    var canUndo = false
    /// The player has made a first move (tips go away).
    var moved = false
    /// The finished picture has come back: time for the win card.
    var won = false
}

/// Frame times for the debug overlay: frames per second and the frames that missed their slot over the last second.
@MainActor
final class FrameStats {
    private var times: [Double] = []
    private(set) var fps = 0.0, worstMs = 0.0, dropped = 0, totalDropped = 0
    /// Average time per frame spent stepping the game and animating (`frame`), and drawing the chrome, in ms.
    private(set) var gameMs = 0.0, drawMs = 0.0
    func addGame(_ s: Double) { gameMs += (s * 1000 - gameMs) * 0.05 }
    func addDraw(_ s: Double) { drawMs += (s * 1000 - drawMs) * 0.05 }
    private var target = 1.0 / 120
    func setTarget(fps: Int) { target = 1 / Double(max(30, fps)) }
    func add(_ dt: Double) {
        times.append(dt)
        if dt > target * 1.5 { totalDropped += 1 }
        let sum = times.reduce(0, +)
        if sum >= 1 {
            fps = Double(times.count) / sum
            worstMs = (times.max() ?? 0) * 1000
            dropped = times.filter { $0 > target * 1.5 }.count
            times.removeAll(keepingCapacity: true)
        }
    }
}

/// Debug: plays a sample level by the golden bot's moves (Resources/Debug/autoplay.json), skipping the waits
/// where nothing moves, so a whole level can be watched (and screenshotted) in a minute or two.
@MainActor
final class Autoplay {
    struct File: Decodable { let levels: [String: GoldenLevelLite] }
    struct GoldenLevelLite: Decodable { let end: Int; let actions: [GoldenLevel.Action] }
    private let actions: [GoldenLevel.Action]
    private var next = 0
    init?(level n: Int) {
        guard let url = Bundle.main.url(forResource: "autoplay", withExtension: "json"),
              let f = try? JSONDecoder().decode(File.self, from: Data(contentsOf: url)), let lv = f.levels[String(n)] else { return nil }
        actions = lv.actions
    }
    func act(on b: Board) {
        while next < actions.count && actions[next].t <= b.ticks {
            switch actions[next] {
            case .place(_, let line): b.place(line)
            case .set(_, let moves): for m in moves where m.piece < b.startPieces.count { b.setPiece(b.startPieces[m.piece], r: m.r, c: m.c) }
            }
            next += 1
        }
    }
    /// When nothing is moving and the next move is a while off, jump the board's clock to just before it.
    func fastForward(_ b: Board, idle: Bool) -> Bool {
        guard idle, !b.sand.isBusy, b.belt.isEmpty, b.pending.isEmpty, next < actions.count, actions[next].t > b.ticks + 20 else { return false }
        var n = 0
        while b.ticks < actions[next].t - 10 && n < 1200 && !b.sand.isBusy { b.tick(); n += 1 }
        return n > 0
    }
}
