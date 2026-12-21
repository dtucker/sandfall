import SandfallKit
import SwiftUI

/// Everything on the board around the sand, drawn as vectors: the frame and drain grate, the belt and the lines of
/// jars, the trays with their pots, jars and stones. Ports of the web's `render`, `drawBlocks`, `drawJar` and
/// `drawShapePot`, with the same numbers. Two layers: `under` (behind the Metal sand) and `over` (on top).
@MainActor
struct BoardChrome {
    let scene: BoardScene
    let L: BoardLayout
    let motion: BoardMotion

    private var t: WorldTheme { scene.theme }
    private var e: EngineConstants { scene.engine }
    private var b: Board { scene.board }
    private func cv(_ k: String) -> Color { t.cv(k).color }

    // MARK: layers

    /// The frame round the picture well (the well and sand are the Metal view).
    func under(_ g: inout GraphicsContext) {
        g.fill(Path(CGRect(x: L.picX - 5, y: L.picY - 5, width: L.P + 10, height: L.P + 10)), with: .color(cv("frame")))
    }

    /// The intro the jars are arriving from (N20d): before its tap they're hidden (the plaque hangs there); after it,
    /// the belt or trays rise into place and each jar hops in, one after another.
    var enter: ArtworkReveal? = nil
    var now = Date()

    func over(_ g: inout GraphicsContext, enter: ArtworkReveal? = nil, now: Date = Date()) {
        // drain grate under the picture; its slots close while a tray holds the sand
        g.fill(rect(L.picX - 5, L.drainY - 2, L.P + 10, 5), with: .color(cv("ink")))
        if !(b.sandHeld && b.level.mode != .belt) {
            var x = L.picX + 6
            var slots = Path()
            while x < L.picX + L.P - 4 { slots.addRect(CGRect(x: x, y: L.drainY - 1, width: 4, height: 3)); x += 10 }
            g.fill(slots, with: .color(cv("yellow")))
        }
        var c = self
        c.enter = enter; c.now = now
        guard let r = enter, !r.done else { c.lower(&g); return }
        let t = r.since(now) ?? -1
        let k = ArtworkReveal.ease(min(1, max(0, (t - ArtworkReveal.jarsFrom + 0.1) / 0.45)))
        guard k > 0 else { return }
        g.drawLayer { l in
            l.opacity = k
            l.translateBy(x: 0, y: (1 - k) * 18)
            c.lower(&l)
        }
    }

    /// Everything below the drain: the belt or trays, the jars, the effects.
    private func lower(_ g: inout GraphicsContext) {
        if b.level.mode == .belt { drawBelt(&g) } else { drawTray(&g); if b.sandHeld && !LevelScreen.showWin { drawHeldPill(&g) } }   // no "move a pot" behind a (debug) win card
        drawCompleting(&g)
        drawParticles(&g)
        for s in motion.sparks {
            g.fill(rect(s.x - 1.5, s.y - 1.5, 3, 3), with: .color(s.col.opacity(max(0, s.life / s.max)).color))
        }
        drawHint(&g)
        if b.level.mode == .belt { drawLines(&g) }
        drawHover(&g)
    }

    /// The pointer's hover (iPad trackpad or mouse): a soft rounded outline round what a click would move.
    private func drawHover(_ g: inout GraphicsContext) {
        guard let h = motion.hover else { return }
        var box: CGRect?
        switch h {
        case .line(let q):
            if q < b.queues.count, let j = b.queues[q].first {
                let lk = motion.look(j), jb = L.jarBox(j.type, engine: e)
                box = CGRect(x: lk.px - jb.w / 2, y: lk.py, width: jb.w, height: jb.h)
            }
        case .piece(let id):
            if let p = b.pieces.first(where: { ObjectIdentifier($0) == id }) {
                if let j = p.jar {
                    let lk = motion.look(j), jb = L.jarBox(j.type, engine: e)
                    box = CGRect(x: lk.px - jb.w / 2, y: lk.py, width: jb.w, height: jb.h)
                } else {
                    let at = motion.drawnPiece(p)
                    let rs = p.cells.map { Double($0[0]) }, cs = p.cells.map { Double($0[1]) }
                    let r0 = at.r + (rs.min() ?? 0), r1 = at.r + (rs.max() ?? 0) + 1
                    let c0 = at.c + (cs.min() ?? 0), c1 = at.c + (cs.max() ?? 0) + 1
                    box = CGRect(x: L.picX + c0 * L.cellW, y: L.gridTop + r0 * L.rowH, width: (c1 - c0) * L.cellW, height: (r1 - r0) * L.rowH)
                }
            }
        }
        guard let r = box?.insetBy(dx: -6, dy: -6) else { return }
        let shape = Path(roundedRect: r, cornerRadius: 10)
        g.fill(shape, with: .color(cv("ink").opacity(0.06)))
        g.stroke(shape, with: .color(cv("ink").opacity(0.35)), lineWidth: 2)
    }

    /// The hint (`drawHint`): a pulsing red box round the jar to move; on a belt an arrow up to the belt, in a tray a
    /// dashed ghost where it should go and a dotted line there.
    private func drawHint(_ g: inout GraphicsContext) {
        guard let h = motion.hint else { return }
        let pulse = scene.reduceMotion ? 0.6 : 0.5 + 0.5 * sin(motion.simT * 5), red = cv("red"), st = StrokeStyle(lineWidth: 3, lineJoin: .miter)
        switch h {
        case .line(let q):
            guard q < b.queues.count, let j = b.queues[q].first else { return }
            let lk = motion.look(j), box = L.jarBox(j.type, engine: e), pad = 5 + 3 * pulse
            g.stroke(Path(CGRect(x: lk.px - box.w / 2 - pad, y: lk.py - pad, width: box.w + pad * 2, height: box.h + pad * 2)), with: .color(red), style: st)
            let ay = lk.py - 14 - 4 * pulse
            var arrow = Path()
            arrow.move(to: CGPoint(x: lk.px, y: ay - 8)); arrow.addLine(to: CGPoint(x: lk.px - 7, y: ay)); arrow.addLine(to: CGPoint(x: lk.px + 7, y: ay)); arrow.closeSubpath()
            g.fill(arrow, with: .color(red))
        case .piece(let k, let space):
            guard let p = b.piece(startIndex: k), let j = p.jar else { return }
            let lk = motion.look(j), box = L.jarBox(j.type, engine: e), pad = 4 + 3 * pulse
            g.stroke(Path(CGRect(x: lk.px - box.w / 2 - pad, y: lk.py - pad, width: box.w + pad * 2, height: box.h + pad * 2)), with: .color(red), style: st)
            let cw = Double(e.types[j.type]!.cw), tx = L.picX + (Double(space) + cw / 2) * L.cellW, ty = L.gridTop + (L.rowH - L.jh) / 2
            g.drawLayer { l in
                l.opacity = 0.5 + 0.4 * pulse
                l.stroke(Path(CGRect(x: tx - box.w / 2 - 2, y: ty - 2, width: box.w + 4, height: min(box.h, L.rowH - 4) + 4)),
                         with: .color(red), style: StrokeStyle(lineWidth: 3, dash: [5, 5]))
                var line = Path()
                line.move(to: CGPoint(x: lk.px, y: lk.py + box.h / 2)); line.addLine(to: CGPoint(x: tx, y: ty + L.jh / 2))
                l.stroke(line, with: .color(red), style: StrokeStyle(lineWidth: 2, dash: [2, 6]))
            }
        }
    }

    // MARK: belt

    private func drawBelt(_ g: inout GraphicsContext) {
        let bx0 = 4.0, bx1 = L.W - 4, by = L.railY, bh = 10.0
        let flash = motion.railFlash > 0
        g.fill(rect(bx0, by, bx1 - bx0, bh), with: .color(flash ? cv("red") : cv("belt")))
        g.drawLayer { l in
            l.clip(to: rect(bx0 + bh, by, bx1 - bx0 - bh * 2, bh))
            let off = (motion.railPhase * e.SPEED * L.gs).truncatingRemainder(dividingBy: 12)
            var treads = Path(), x = bx0 - 12 + off
            while x < bx1 { treads.addRect(CGRect(x: x, y: by + 3, width: 5, height: bh - 6)); x += 12 }
            l.fill(treads, with: .color(cv("tread")))
        }
        for cx in [bx0 + bh / 2, bx1 - bh / 2] {
            let r = bh / 2 + 2, c = Path(ellipseIn: CGRect(x: cx - r, y: by + bh / 2 - r, width: r * 2, height: r * 2))
            g.fill(c, with: .color(cv("roller")))
            g.stroke(c, with: .color(cv("ink")), lineWidth: 2)
        }
        // belt space: one pip per jar the belt can hold
        let used = b.belt.count + b.pending.count, N = b.slots
        for i in 0..<N {
            let cx = L.W / 2 + (Double(i) - Double(N - 1) / 2) * 14, cy = by + bh + 9
            if i < used { g.fill(rect(cx - 4, cy - 4, 8, 8), with: .color(flash ? cv("red") : cv("text"))) }
            else { g.stroke(rect(cx - 3.5, cy - 3.5, 7, 7), with: .color(cv("text")), lineWidth: 1.5) }
        }
        // jars riding the belt, and any waiting to board at the left
        for j in b.belt { paintJar(&g, j, alpha: motion.look(j).fade) }
        for j in b.pending { paintJar(&g, j, alpha: 0.9) }
    }

    /// The lines of waiting jars: the front one full size, the next rows smaller and faded. Drawn last, as on the web.
    private func drawLines(_ g: inout GraphicsContext) {
        for (qi, q) in b.queues.enumerated() {
            let QR = L.qRows
            for r in stride(from: min(q.count, QR) - 1, through: 0, by: -1) {
                let j = q[r], lk = motion.look(j), sc = L.qScale(lk.py)
                g.drawLayer { l in
                    if sc < 1 { l.translateBy(x: lk.px, y: lk.py); l.scaleBy(x: sc, y: sc); l.translateBy(x: -lk.px, y: -lk.py) }
                    paintJar(&l, j, alpha: r == 0 ? 1 : 0.72)
                }
            }
            if q.count > QR {
                let text = Text("+\(q.count - QR) MORE").font(t.body(weight: 600, size: 11)).foregroundStyle(cv("text"))
                g.draw(text, at: CGPoint(x: L.qX(qi), y: L.qTop + L.qRowY(QR) - 2), anchor: .top)
            }
        }
    }

    // MARK: trays

    private func drawTray(_ g: inout GraphicsContext) {
        let cw = L.cellW, rh = L.rowH, box = rect(L.picX - 5, L.gridTop - 6, L.P + 10, Double(L.rows) * rh + 6)
        g.fill(box, with: .color(cv("card")))
        // the top edge is where jars touch the sand
        g.fill(rect(L.picX - 5, L.gridTop - 6, L.P + 10, rh + 2), with: .color(cv("tone")))
        g.stroke(box, with: .color(cv("ink")), lineWidth: 2)
        // both trays snap to spaces, so show them
        var dots = Path()
        for r in 0..<L.rows { for c in 0..<L.cols {
            dots.addEllipse(in: CGRect(x: L.picX + (Double(c) + 0.5) * cw - 2, y: L.gridTop + (Double(r) + 0.5) * rh - 4, width: 4, height: 4))
        } }
        g.fill(dots, with: .color(Color(.sRGB, red: 21 / 255, green: 21 / 255, blue: 21 / 255, opacity: 0.22)))
        // a swatch over each space shows the colour sitting at its opening right now
        for k in 0..<L.cols {
            let top = b.swatchColour(space: k)
            if top < 0 { continue }
            let c = Path(ellipseIn: CGRect(x: L.picX + (Double(k) + 0.5) * cw - 5, y: L.drainY + 1 - 5, width: 10, height: 10))
            g.fill(c, with: .color(scene.colour(top).color))
            g.stroke(c, with: .color(cv("ink")), lineWidth: 1.5)
        }
        // light up the exact stretch of sand each top jar is touching
        for p in b.pieces where p.jar != nil && p.r <= e.TOUCH {
            for (lo, hi) in b.spans(p) where hi >= lo {
                g.fill(rect(L.picX + Double(lo) * L.gs, L.drainY - 2, Double(hi - lo + 1) * L.gs, 5), with: .color(scene.colour(p.jar!.c).color))
            }
        }
        for p in b.pieces where p.jar == nil { drawStone(&g, p) }
        for p in b.pieces where p.isShape {
            let at = motion.drawnPiece(p)
            drawShapePot(&g, p.cells, p.jar!, r: at.r, c: at.c + shake(p) / L.cellW, lifted: motion.drag?.piece === p)
        }
        for p in b.pieces where p.jar != nil && !p.isShape {
            let j = p.jar!, lk = motion.look(j)
            if b.isDrinking(p) {
                let r = L.cellW * 0.48, cy = lk.py + L.jh * 0.55
                g.fill(Path(ellipseIn: CGRect(x: lk.px - r, y: cy - r, width: r * 2, height: r * 2)),
                       with: .color(scene.colour(j.c).opacity(0.28).color))
            }
            let held = motion.drag?.piece === p
            if held {
                let box = L.jarBox(j.type, engine: e)
                g.fill(rect(lk.px - box.w * 0.4, lk.py + box.h + 2, box.w * 0.8, 3), with: .color(cv("ink")))
            }
            paintJar(&g, j, alpha: 1, dx: shake(p), dy: held ? 3 : 0)
        }
    }

    /// A stone: a flat slab joined across its cells, one paper dot per cell.
    private func drawStone(_ g: inout GraphicsContext, _ p: PlayPiece) {
        let cw = L.cellW, rh = L.rowH, ins = 3.0, at = motion.drawnPiece(p), o0 = L.trayOrigin(r: at.r, c: at.c)
        var oy = o0.y - 2
        let o = (x: o0.x + shake(p), y: o0.y)
        if let b = motion.pieceBump[ObjectIdentifier(p)] { let u = 1 - b / BoardMotion.BUMP; oy += sin(u * .pi) * (1 - u) * 3 }
        let has = { (a: Int, b: Int) in p.cells.contains { $0[0] == a && $0[1] == b } }
        var slab = Path(), marks = Path()
        for cell in p.cells {
            let a = cell[0], bb = cell[1], x = o.x + Double(bb) * cw, y = oy + Double(a) * rh
            slab.addRect(CGRect(x: x + ins, y: y + ins, width: cw - ins * 2, height: rh - ins * 2))
            if has(a, bb + 1) { slab.addRect(CGRect(x: x + cw - ins - 1, y: y + ins, width: ins * 2 + 2, height: rh - ins * 2)) }
            if has(a + 1, bb) { slab.addRect(CGRect(x: x + ins, y: y + rh - ins - 1, width: cw - ins * 2, height: ins * 2 + 2)) }
            if has(a, bb + 1) && has(a + 1, bb) && has(a + 1, bb + 1) {
                slab.addRect(CGRect(x: x + cw - ins - 1, y: y + rh - ins - 1, width: ins * 2 + 2, height: ins * 2 + 2))
            }
            let r = max(2.5, cw * 0.07)
            marks.addEllipse(in: CGRect(x: x + cw / 2 - r, y: y + rh / 2 - r, width: r * 2, height: r * 2))
        }
        if motion.drag?.piece === p { g.fill(slab.offsetBy(dx: 4, dy: 4), with: .color(cv("ink"))) }
        g.fill(slab, with: .color(cv("stone")))
        g.fill(marks, with: .color(cv("stoneMark")))
    }

    /// A shaped pot (blocks levels): a rim in its colour round tinted glass, outlined along its outside edges only.
    private func drawShapePot(_ g: inout GraphicsContext, _ cells: [[Int]], _ j: PlayJar, r: Double, c: Double, lifted: Bool = false) {
        let cw = L.cellW, rh = L.rowH, o = L.trayOrigin(r: r, c: c), ox = o.x, oy = o.y
        let has = { (a: Int, b: Int) in cells.contains { $0[0] == a && $0[1] == b } }
        let col = scene.colour(j.c), RIM = 2.5, IN = max(6, min(cw, rh) * 0.11)
        func cellRect(_ a: Int, _ b: Int, _ d: Double) -> CGRect {
            let x = ox + Double(b) * cw, y = oy + Double(a) * rh
            let l = has(a, b - 1) ? 0 : d, r = has(a, b + 1) ? 0 : d, tp = has(a - 1, b) ? 0 : d, bt = has(a + 1, b) ? 0 : d
            return CGRect(x: x + l, y: y + tp, width: cw - l - r, height: rh - tp - bt)
        }
        func shape(_ d: Double) -> Path {
            var s = Path()
            for c in cells { let r = cellRect(c[0], c[1], d); s.addRect(CGRect(x: r.minX, y: r.minY, width: r.width + 0.5, height: r.height + 0.5)) }
            return s
        }
        func outline(_ d: Double) -> Path {
            var s = Path()
            for cell in cells {
                let a = cell[0], bb = cell[1], x = ox + Double(bb) * cw, y = oy + Double(a) * rh
                let ext = { (n: Bool, dg: Bool) -> Double in n ? (dg ? -d : 0) : d }
                if !has(a - 1, bb) { let l = ext(has(a, bb - 1), has(a - 1, bb - 1)), r = ext(has(a, bb + 1), has(a - 1, bb + 1)); s.move(to: pt(x + l, y + d)); s.addLine(to: pt(x + cw - r, y + d)) }
                if !has(a + 1, bb) { let l = ext(has(a, bb - 1), has(a + 1, bb - 1)), r = ext(has(a, bb + 1), has(a + 1, bb + 1)); s.move(to: pt(x + l, y + rh - d)); s.addLine(to: pt(x + cw - r, y + rh - d)) }
                if !has(a, bb - 1) { let tp = ext(has(a - 1, bb), has(a - 1, bb - 1)), bt = ext(has(a + 1, bb), has(a + 1, bb - 1)); s.move(to: pt(x + d, y + tp)); s.addLine(to: pt(x + d, y + rh - bt)) }
                if !has(a, bb + 1) { let tp = ext(has(a - 1, bb), has(a - 1, bb + 1)), bt = ext(has(a + 1, bb), has(a + 1, bb + 1)); s.move(to: pt(x + cw - d, y + tp)); s.addLine(to: pt(x + cw - d, y + rh - bt)) }
            }
            return s
        }
        // shadow, a little below
        g.drawLayer { l in
            l.translateBy(x: lifted ? 4 : 0, y: lifted ? 6 : 2)
            l.fill(shape(RIM), with: .color(cv("ink").opacity(lifted ? 0.2 : 0.12)))
        }
        // rim in the pot's colour, lit along the top; then the glass
        if scene.patterns && j.c >= 0 { g.fill(shape(RIM), with: SandPattern.shading(scene, j.c, gs: L.gs)) } else { g.fill(shape(RIM), with: .color(col.color)) }
        g.drawLayer { l in
            l.clip(to: shape(RIM))
            l.fill(rect(ox - cw, oy - rh, cw * 9, IN * 0.45 + RIM), with: .color(.white.opacity(0.28)))
        }
        g.fill(shape(IN), with: .color(scene.glass(j.c).color))
        // sand: fills the shape from its lowest row up
        let frac = motion.shownFraction(j)
        if frac > 0 {
            g.drawLayer { l in
                l.clip(to: shape(IN))
                var rows: [Int: Int] = [:]
                for cell in cells { rows[cell[0], default: 0] += 1 }
                var left = frac * Double(cells.count)
                var sand = Path(), tops = Path()
                for a in rows.keys.sorted(by: >) where left > 0 {
                    let k = Double(rows[a]!), f = min(1, left / k); left -= k
                    let y0 = oy + Double(a) * rh + (1 - f) * rh
                    for cell in cells where cell[0] == a {
                        let x = ox + Double(cell[1]) * cw - 2
                        sand.addRect(CGRect(x: x, y: y0, width: cw + 4, height: rh * f + 2))
                        if f < 1 { tops.addRect(CGRect(x: x, y: y0, width: cw + 4, height: 1.5)) }
                    }
                }
                l.fill(sand, with: SandPattern.shading(scene, j.c, gs: L.gs))
                l.fill(tops, with: .color(scene.topShade(j.c).color))
            }
        }
        // glass shading: a highlight down the left inside edge of each cell column that faces out
        g.drawLayer { l in
            l.clip(to: shape(IN))
            var hl = Path()
            for cell in cells where !has(cell[0], cell[1] - 1) {
                let a = cell[0], bb = cell[1], r = cellRect(a, bb, IN)
                let top = has(a - 1, bb) ? 0.0 : 4, bot = has(a + 1, bb) ? 0.0 : 6
                hl.addRect(CGRect(x: r.minX + 3, y: r.minY + top, width: max(2, cw * 0.05), height: r.height - top - bot))
            }
            l.fill(hl, with: .color(.white.opacity(0.45)))
        }
        // inside corners get filled back in with the rim
        var notch = Path()
        for cell in cells {
            let a = cell[0], bb = cell[1], x = ox + Double(bb) * cw, y = oy + Double(a) * rh
            for (da, db) in [(-1, -1), (-1, 1), (1, -1), (1, 1)] where has(a + da, bb) && has(a, bb + db) && !has(a + da, bb + db) {
                notch.addRect(CGRect(x: db < 0 ? x : x + cw - IN, y: da < 0 ? y : y + rh - IN, width: IN, height: IN))
            }
        }
        g.fill(notch, with: .color(col.color))
        let round = StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round)
        g.stroke(outline(IN), with: .color(.black.opacity(0.13)), style: round)
        g.stroke(outline(RIM), with: .color(cv("ink")), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
    }

    /// A held-back piece shakes sideways for a moment (`nudge`).
    private func shake(_ p: PlayPiece) -> Double {
        guard let n = motion.nudge, n.piece === p, !scene.reduceMotion else { return 0 }
        return sin(n.t * 70) * 3
    }

    /// The tray holds its sand until the first move: say so right where the sand would fall.
    private func drawHeldPill(_ g: inout GraphicsContext) {
        let text = g.resolve(Text("Move a pot to start the sand").font(t.body(weight: 600, size: 12)).foregroundStyle(.white))
        let tw = text.measure(in: CGSize(width: 1000, height: 100)).width + 26, th = 26.0
        let cx = L.picX + L.P / 2, by = L.drainY - th - 10
        let pill = Path(roundedRect: CGRect(x: cx - tw / 2, y: by, width: tw, height: th), cornerRadius: th / 2)
        g.drawLayer { l in
            l.opacity = 0.88 + 0.12 * sin(motion.simT * 3)
            l.fill(pill, with: .color(cv("ink")))
            l.draw(text, at: CGPoint(x: cx, y: by + th / 2 + 0.5), anchor: .center)
        }
    }

    // MARK: jars

    /// A jar at its drawn place (`paintJar`): a squash when it lands, a wobble while sand pours in. `scale` grows it
    /// about its middle, `sx`/`sy` squash it about its base (the hop away uses both).
    func paintJar(_ g: inout GraphicsContext, _ j: PlayJar, alpha: Double, dx: Double = 0, dy: Double = 0, scale: Double = 1, sx sx0: Double = 1, sy sy0: Double = 1) {
        let lk = motion.look(j), box = L.jarBox(j.type, engine: e)
        var dy = dy, scale = scale, alpha = alpha
        if let r = enter, !r.done {
            // the intro's arrival (N20d): left to right and top row first, each hops up from below with a bounce
            let order = Int(((lk.px - L.picX) / max(1, L.P) * 7).rounded()) + Int(max(0, (lk.py - L.drainY) / 46))
            let k = r.jarIn(at: now, order: order)
            if k <= 0 { return }
            if k < 1 {
                dy += -(1 - k) * 46 + sin(k * .pi) * 22
                scale *= 0.35 + 0.65 * ArtworkReveal.spring(k)
                alpha *= min(1, k * 4)
            }
        }
        let x = lk.px + dx, y = lk.py - dy
        var sx = sx0, sy = sy0
        if lk.bump > 0 { let u = 1 - lk.bump / BoardMotion.BUMP, d = sin(u * .pi) * (1 - u) * 1.8; sx += 0.09 * d; sy -= 0.11 * d }
        if lk.pourA > 0.02 { let w = sin(motion.simT * 22 + Double(lk.id)) * 0.022 * lk.pourA; sx += w; sy -= w }
        g.drawLayer { l in
            if sx != 1 || sy != 1 { l.translateBy(x: x, y: y + box.h); l.scaleBy(x: sx, y: sy); l.translateBy(x: -x, y: -(y + box.h)) }
            if scale != 1 { l.translateBy(x: x, y: y + box.h / 2); l.scaleBy(x: scale, y: scale); l.translateBy(x: -x, y: -(y + box.h / 2)) }
            drawJar(&l, j.type, x: x, y: y, w: box.w, h: box.h, c: j.c, frac: motion.shownFraction(j), alpha: alpha)
        }
    }

    /// Finished jars crouch, then hop up and fade; a full pot lifts away and fades.
    private func drawCompleting(_ g: inout GraphicsContext) {
        let H = BoardMotion.HOP_CROUCH
        for c in motion.completing {
            let j = c.jar
            if j.type == "shape", let cells = j.cells {
                let u = max(0, (c.t - H) / 0.5), lk = motion.look(j)
                let r = (lk.py - 4 - L.gridTop) / L.rowH, col = (lk.px - L.picX) / L.cellW - 0.5
                g.drawLayer { l in
                    l.opacity = max(0, 1 - u)
                    l.translateBy(x: 0, y: -u * L.rowH * 0.6)
                    drawShapePot(&l, cells, j, r: r, c: col)
                }
                continue
            }
            if c.t < H {
                let a = sin((c.t / H) * .pi / 2)
                paintJar(&g, j, alpha: 1, sx: 1 + 0.12 * a, sy: 1 - 0.15 * a)
            } else {
                let u = min(1, (c.t - H) / 0.5), lift = (1 - pow(1 - u, 3)) * L.jh * 0.8
                paintJar(&g, j, alpha: 1 - u, dy: lift, scale: 1 + u * 0.12, sx: 1 - 0.06 * (1 - u), sy: 1 + 0.1 * (1 - u))
            }
        }
    }

    /// Grains in flight: each drops straight down under gravity into the opening nearest it.
    private func drawParticles(_ g: inout GraphicsContext) {
        let ps = L.gs * 2.4
        for p in motion.particles where p.t >= 0 {
            let u = min(1, p.t / p.d), j = p.jar, lk = motion.look(j), ty = lk.py + 2
            var x: Double
            if j.type == "shape", let cells = j.cells {
                let sc = (lk.px - L.picX) / L.cellW - 0.5
                let tops = cells.filter { $0[0] == 0 }.map { L.picX + (sc + Double($0[1]) + 0.5) * L.cellW }
                let tx = tops.min { abs($0 - p.x0) < abs($1 - p.x0) } ?? lk.px
                x = p.x0 + (max(tx - L.cellW * 0.35, min(tx + L.cellW * 0.35, p.x0)) - p.x0) * u
            } else {
                let t = e.types[j.type]!, bw = L.jarBox(j.type, engine: e).w
                let ops = (t.necks ?? [0]).map { (dx: $0 * bw, half: t.mouth * bw / 2) }
                let o = ops.min { abs(lk.px + $0.dx - p.x0) < abs(lk.px + $1.dx - p.x0) }!
                let half = max(1, o.half - ps), ox = lk.px + o.dx
                x = max(ox - half, min(ox + half, p.x0))
            }
            let y = p.y0 + (ty - p.y0) * u * u
            g.fill(rect(x - ps / 2, y - ps / 2, ps, ps), with: .color(p.col.color))
        }
    }

    /// One jar (`drawJar`): x is its centre line, y the top of its drawing box.
    func drawJar(_ g: inout GraphicsContext, _ type: String, x: Double, y: Double, w: Double, h: Double, c: Int, frac: Double, alpha: Double) {
        g.drawLayer { g in
            g.opacity = alpha
            let col = scene.colour(c), ink = cv("ink")
            // contact shadow
            let rx = w * (type == "vial" ? 0.26 : type == "flask" ? 0.36 : 0.44), ry = max(2, h * 0.035)
            g.fill(Path(ellipseIn: CGRect(x: x - rx, y: y + h + 1 - ry, width: rx * 2, height: ry * 2)), with: .color(ink.opacity(0.14)))
            let parts = Self.shape(type, x, y, w, h), gfill = scene.glass(c).color
            g.fill(parts.body, with: .color(gfill))
            g.drawLayer { l in
                l.clip(to: parts.body)
                if frac > 0 {
                    // the sand level follows the shape's real volume, so a round flask fills its belly first
                    let fy = y + h - h * FillTable.height(type, min(1, frac))
                    l.fill(rect(x - w / 2, fy, w, y + h - fy), with: SandPattern.shading(scene, c, gs: L.gs))
                    l.fill(rect(x - w / 2, fy, w, max(1.2, h * 0.018)), with: .color(scene.topShade(c).color))
                }
                // the far side of the glass is a touch darker, the near side catches the light
                l.fill(rect(x + w * 0.18, y, w * 0.4, h), with: .color(.black.opacity(0.035)))
                l.fill(rr(x - w * 0.33, y + h * 0.3, max(2, w * 0.075), h * 0.42, w * 0.04), with: .color(.white.opacity(0.55)))
            }
            for nk in parts.necks {
                let p = Path(nk)
                g.fill(p, with: .color(gfill))
                g.stroke(p, with: .color(ink), lineWidth: 1.4)
            }
            g.stroke(parts.body, with: .color(ink), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
            for lid in parts.lids {
                let r = min(lid.height * 0.45, lid.width * 0.3), lh2 = lid.height * 1.15, ly2 = lid.minY - lid.height * 0.1
                let p = rr(lid.minX, ly2, lid.width, lh2, r)
                // with colour patterns on, the lid carries the colour's marks too
                if scene.patterns && c >= 0 { g.fill(p, with: SandPattern.shading(scene, c, gs: L.gs)) } else { g.fill(p, with: .color(col.color)) }
                g.drawLayer { l in
                    l.clip(to: p)
                    l.fill(rect(lid.minX, ly2, lid.width, lh2 * 0.38), with: .color(.white.opacity(0.32)))
                    l.fill(rect(lid.minX, ly2 + lh2 * 0.78, lid.width, lh2 * 0.22), with: .color(.black.opacity(0.14)))
                }
                g.stroke(p, with: .color(ink), lineWidth: 1.4)
            }
        }
    }

    /// The inside of a jar shape, and where its necks and lids go (`shapePath`).
    static func shape(_ t: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double) -> (body: Path, necks: [CGRect], lids: [CGRect]) {
        var p = Path()
        switch t {
        case "vial":
            let bw = w * 0.56, top = y + h * 0.09
            p.move(to: pt(x - bw / 2, top)); p.addLine(to: pt(x + bw / 2, top)); p.addLine(to: pt(x + bw / 2, y + h - bw / 2))
            p.addArc(center: pt(x, y + h - bw / 2), radius: bw / 2, startAngle: .radians(0), endAngle: .radians(.pi), clockwise: false)
            p.closeSubpath()
            return (p, [], [CGRect(x: x - bw * 0.42, y: y, width: bw * 0.84, height: h * 0.1)])
        case "flask":
            let n = w * 0.17, R = min(w * 0.5, h * 0.36), cy = y + h - R, top = y + h * 0.07
            let s = (max(0, R * R - n * n)).squareRoot()
            p.move(to: pt(x - n, top)); p.addLine(to: pt(x - n, cy - s))
            p.addArc(center: pt(x, cy), radius: R, startAngle: .radians(atan2(-s, -n)), endAngle: .radians(atan2(-s, n)), clockwise: true)
            p.addLine(to: pt(x + n, top)); p.closeSubpath()
            return (p, [], [CGRect(x: x - w * 0.22, y: y, width: w * 0.44, height: h * 0.08)])
        case "bottle":
            let r = w * 0.2
            p.move(to: pt(x - w * 0.18, y + h * 0.04)); p.addLine(to: pt(x - w * 0.18, y + h * 0.22))
            p.addQuadCurve(to: pt(x - w * 0.5, y + h * 0.34), control: pt(x - w * 0.5, y + h * 0.25))
            p.addLine(to: pt(x - w * 0.5, y + h - r)); p.addQuadCurve(to: pt(x - w * 0.5 + r, y + h), control: pt(x - w * 0.5, y + h))
            p.addLine(to: pt(x + w * 0.5 - r, y + h)); p.addQuadCurve(to: pt(x + w * 0.5, y + h - r), control: pt(x + w * 0.5, y + h))
            p.addLine(to: pt(x + w * 0.5, y + h * 0.34)); p.addQuadCurve(to: pt(x + w * 0.18, y + h * 0.22), control: pt(x + w * 0.5, y + h * 0.25))
            p.addLine(to: pt(x + w * 0.18, y + h * 0.04)); p.closeSubpath()
            return (p, [], [CGRect(x: x - w * 0.22, y: y, width: w * 0.44, height: h * 0.05)])
        case "jug":
            p = rr(x - w / 2, y + h * 0.18, w, h * 0.82, h * 0.2)
            let nk = w * 0.2
            return (p, [-0.25, 0.25].map { CGRect(x: x + $0 * w - nk / 2, y: y + h * 0.075, width: nk, height: h * 0.12) },
                    [-0.25, 0.25].map { CGRect(x: x + $0 * w - nk * 0.62, y: y, width: nk * 1.24, height: h * 0.095) })
        default:
            p = rr(x - w / 2, y + h * 0.19, w, h * 0.81, w * 0.26)
            return (p, [CGRect(x: x - w * 0.3, y: y + h * 0.075, width: w * 0.6, height: h * 0.13)],
                    [CGRect(x: x - w * 0.37, y: y, width: w * 0.74, height: h * 0.095)])
        }
    }
}

/// How high the sand sits in each jar shape when it is some fraction full (the web's `FILL` / `fillHeight`):
/// the shape is traced at 100 x 132 and its area counted row by row from the bottom.
@MainActor
enum FillTable {
    private static var rows: [String: [Double]] = [:]
    static func height(_ type: String, _ frac: Double) -> Double {
        if frac <= 0 { return 0 }
        if frac >= 1 { return 1 }
        let r = table(type)
        var lo = 0, hi = r.count - 1
        while lo < hi { let m = (lo + hi) >> 1; if r[m] < frac { lo = m + 1 } else { hi = m } }
        return Double(lo + 1) / Double(r.count)
    }
    static func table(_ type: String) -> [Double] {
        if let r = rows[type] { return r }
        let bh: Double = type == "bottle" ? 2.2 : 1, bw: Double = type == "jug" ? 1.7 : 1
        let w = 100 * bw, h = 132 * bh
        let path = BoardChrome.shape(type, 0, 0, w, h).body.cgPath
        var out: [Double] = [], total = 0.0
        var yy = h - 0.5
        while yy > 0 {
            var n = 0, xx = -w / 2 + 0.5
            while xx < w / 2 { if path.contains(CGPoint(x: xx, y: yy), using: .winding) { n += 1 }; xx += 1 }
            total += Double(n); out.append(total); yy -= 1
        }
        let r = total > 0 ? out.map { $0 / total } : out.indices.map { Double($0 + 1) / Double(out.count) }
        rows[type] = r
        return r
    }
}

/// Grainy sand for inside jars and pots (`potPattern`): a 16 x 16 tile of the colour's four shades, one point per
/// grain, repeated.
@MainActor
enum SandPattern {
    private static var tiles: [String: Image] = [:]
    /// Jar sand (`potPattern`): a 16-grain tile of the colour's four shades at random. With colour patterns on, a
    /// 42-grain tile drawn at the picture's grain size `gs`, carrying the colour's marks, so jars match the picture.
    static func shading(_ scene: BoardScene, _ c: Int, gs: Double) -> GraphicsContext.Shading {
        let cb = scene.patterns && c >= 0
        let N = cb ? 42 : 16, px = cb ? max(1, Int(gs.rounded())) : 1
        let key = "\(scene.n):\(c):\(cb ? px : 0)"
        if tiles[key] == nil {
            let sh = c >= 0 && c < scene.shades.count ? scene.shades[c] : [RGBA(hex: 0xcfcbe0), RGBA(hex: 0xe4e0f2), RGBA(hex: 0xf4f1ff), RGBA(hex: 0xffffff)]
            let ink = cb ? scene.inks[c].rgba8 : (0, 0, 0, 0)
            let S = N * px
            var out = [UInt8](repeating: 255, count: S * S * 4)
            var rng = SystemRandomNumberGenerator()
            for gy in 0..<N { for gx in 0..<N {
                let r = Double.random(in: 0..<1, using: &rng)
                let col = cb && ColourPatterns.mark(c, gx, gy) ? ink : sh[r < 0.15 ? 0 : r < 0.6 ? 1 : r < 0.9 ? 2 : 3].rgba8
                for dy in 0..<px { for dx in 0..<px {
                    let o = ((gy * px + dy) * S + gx * px + dx) * 4
                    out[o] = col.0; out[o + 1] = col.1; out[o + 2] = col.2
                } }
            } }
            let cg = CGImage(width: S, height: S, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: S * 4,
                             space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                             provider: CGDataProvider(data: Data(out) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
            tiles[key] = Image(decorative: cg, scale: 1).interpolation(.none)
        }
        return .tiledImage(tiles[key]!, origin: .zero, sourceRect: CGRect(x: 0, y: 0, width: 1, height: 1), scale: 1)
    }
}

private func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
private func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path { Path(CGRect(x: x, y: y, width: w, height: h)) }
/// The web's `rr`/`roundPath`: corners rounded with arcs, the radius capped at half the shorter side.
private func rr(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
    Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: max(0, min(r, w / 2, h / 2)), style: .circular)
}
