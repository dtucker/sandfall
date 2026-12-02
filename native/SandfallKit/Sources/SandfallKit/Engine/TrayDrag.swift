import Foundation

/// JS `Math.round`: halves go up (toward +infinity), exactly.
@inline(__always) func jsRound(_ x: Double) -> Double { let f = x.rounded(.down); return x - f >= 0.5 ? f + 1 : f }
/// JS `Math.sign` for the values used here.
@inline(__always) func jsSign(_ x: Double) -> Double { x > 0 ? 1 : x < 0 ? -1 : x }

/// Dragging a piece around a tray: the web version's `dragSlide` (slide levels: one axis at a time, pushing jars in
/// the way, turning at grid lines), `dragFree` (blocks: the pot travels along grid lines toward the finger like a car
/// on a street grid) and `endDrag` (where everything snaps on release), ported exactly.
public final class TrayDrag {
    public enum Axis { case c, r }
    public let board: Board
    public let piece: PlayPiece
    /// Tray cell size on screen, in points: finger offsets are measured in points like the web's pixels.
    public let cellW: Double, rowH: Double
    let r0: Double, c0: Double
    public private(set) var axis: Axis?
    var lastAx: Axis?
    let rows: Int, cols: Int, eps: Double
    static let topSnap = 0.75

    public init(board: Board, piece: PlayPiece, cellW: Double, rowH: Double) {
        self.board = board; self.piece = piece; self.cellW = cellW; self.rowH = rowH
        r0 = piece.r; c0 = piece.c
        rows = board.level.tray!.rows; cols = board.level.tray!.cols; eps = board.engine.EPS
    }

    var pieces: [PlayPiece] { board.pieces }

    /// The finger is now (dx, dy) points from where the drag began. Returns whether the piece is held back
    /// (for the bump feedback).
    @discardableResult
    public func move(dx: Double, dy: Double) -> Bool {
        if before == nil { before = board.snapshot() }
        let was = pieces.map { ($0.r, $0.c) }
        let blocked = board.level.mode == .blocks ? dragFree(dx, dy) : dragSlide(dx, dy)
        // the first time anything moves, it counts as a move and can be undone
        if !moved && !zip(was, pieces).allSatisfy({ $0.0 == $1.r && $0.1 == $1.c }) { moved = true; board.noteMove(before: before!) }
        return blocked
    }
    var before: Board.Snapshot?
    public private(set) var moved = false

    /// Let go. Returns where pieces snap to (they glide there; `Board` animates it), and starts the sand flowing.
    @discardableResult
    public func end() -> [(piece: PlayPiece, r: Double, c: Double)] {
        let p = piece
        var out: [(PlayPiece, Double, Double)] = []
        if board.level.mode == .slide {
            // every jar glides to the nearest space; a jar dragged up to near the top goes all the way
            let up = axis == .r && p.r < Self.topSnap
            for q in pieces { out.append((q, up ? (q.r + 1e-6).rounded(.down) : jsRound(q.r), jsRound(q.c))) }
        } else if pieces.contains(where: { $0 === p }) {
            // the piece settles into the nearest open space, preferring the top row when it is close
            func uniq(_ a: [Double]) -> [Double] { var o: [Double] = []; for v in a where !o.contains(v) { o.append(v) }; return o }
            let rs = uniq([jsRound(p.r), p.r.rounded(.down), p.r.rounded(.up)]), cs = uniq([jsRound(p.c), p.c.rounded(.down), p.c.rounded(.up)])
            var opts: [(r: Double, c: Double, d: Double, i: Int)] = []
            for r in rs { for c in cs { opts.append((r, c, abs(r - p.r) + abs(c - p.c) - (r == 0 && p.r < Self.topSnap ? 1 : 0), opts.count)) } }
            opts.sort { $0.d != $1.d ? $0.d < $1.d : $0.i < $1.i }
            let best = opts.first { !overlaps(p, $0.r, $0.c) }.map { ($0.r, $0.c) } ?? (r0, c0)
            out.append((p, best.0, best.1))
        }
        board.snap(out)
        return out.map { (piece: $0.0, r: $0.1, c: $0.2) }
    }

    func overlaps(_ p: PlayPiece, _ r: Double, _ c: Double) -> Bool {
        let GR = Double(rows), GC = Double(cols)
        return p.cells.contains { cell in
            let a = Double(cell[0]), b = Double(cell[1])
            if r + a < -eps || c + b < -eps || r + a + 1 > GR + eps || c + b + 1 > GC + eps { return true }
            return pieces.contains { q in q !== p && q.cells.contains { qc in
                abs(q.r + Double(qc[0]) - (r + a)) < 1 - eps && abs(q.c + Double(qc[1]) - (c + b)) < 1 - eps } }
        }
    }

    // ---- shared moves ----

    @inline(__always) func get(_ p: PlayPiece, _ ax: Axis) -> Double { ax == .c ? p.c : p.r }
    @inline(__always) func set(_ p: PlayPiece, _ ax: Axis, _ v: Double) { if ax == .c { p.c = v } else { p.r = v } }
    @inline(__always) func other(_ ax: Axis) -> Axis { ax == .c ? .r : .c }
    @inline(__always) func offGrid(_ v: Double) -> Bool { abs(v - jsRound(v)) > 1e-3 }

    /// How far the pieces in S can travel along the axis in direction s, up to max.
    func sweep(_ S: [PlayPiece], _ axis: Axis, _ s: Double, _ max: Double) -> Double {
        var lim = max
        let size = Double(axis == .c ? cols : rows)
        for p in S {
            for cell in p.cells {
                let r = p.r + Double(cell[0]), c = p.c + Double(cell[1])
                let pos = axis == .c ? c : r
                lim = Swift.min(lim, s > 0 ? size - (pos + 1) : pos)
                for q in pieces where !S.contains(where: { $0 === q }) {
                    for qcell in q.cells {
                        let qr = q.r + Double(qcell[0]), qc = q.c + Double(qcell[1])
                        if (axis == .c ? abs(qr - r) : abs(qc - c)) >= 1 - eps { continue }
                        let qpos = axis == .c ? qc : qr
                        let gap = s > 0 ? qpos - (pos + 1) : pos - (qpos + 1)
                        if gap > -eps { lim = Swift.min(lim, Swift.max(0, gap)) }
                    }
                }
            }
        }
        return Swift.max(0, lim)
    }

    /// Slide tray: the dragged jar and every jar touching it in the direction of travel.
    func pushTrain(_ p: PlayPiece, _ axis: Axis, _ s: Double) -> [PlayPiece] {
        var train = [p]
        var grew = true
        while grew {
            grew = false
            for q in pieces where !train.contains(where: { $0 === q }) {
                let touching = train.contains { t in t.cells.contains { tc in q.cells.contains { qc in
                    let r = t.r + Double(tc[0]), c = t.c + Double(tc[1]), qr = q.r + Double(qc[0]), qcc = q.c + Double(qc[1])
                    if (axis == .c ? abs(qr - r) : abs(qcc - c)) >= 1 - eps { return false }
                    let gap = axis == .c ? (s > 0 ? qcc - (c + 1) : c - (qcc + 1)) : (s > 0 ? qr - (r + 1) : r - (qr + 1))
                    return gap > -eps && gap < 0.01
                } } }
                if touching { train.append(q); grew = true }
            }
        }
        return train
    }

    /// Move pieces S along one axis toward offset d, stopping at contact. Returns how far they went.
    @discardableResult
    func shift(_ S: [PlayPiece], _ axis: Axis, _ d: Double) -> Double {
        if abs(d) < 1e-5 { return 0 }
        let s = jsSign(d), t = sweep(S, axis, s, abs(d))
        if t > 0 { for q in S { set(q, axis, get(q, axis) + s * t) } }
        return s * t
    }

    /// Could these pieces move along ax in direction s if they sat on the nearest grid line across it?
    func canTurn(_ S: [PlayPiece], _ ax: Axis, _ s: Double) -> Bool {
        let o = other(ax), save = S.map { get($0, o) }
        for q in S { set(q, o, jsRound(get(q, o))) }
        let room = sweep(S, ax, s, 0.5)
        for (i, q) in S.enumerated() { set(q, o, save[i]) }
        return room > 0.05
    }

    func laneStep(_ p: PlayPiece, _ ax: Axis, _ target: Double) -> Double {
        let pos = get(p, ax), w = target - pos
        if abs(w) < 1e-4 { return 0 }
        let s = jsSign(w)
        // no further than the next grid line, so the piece gets a chance to turn there
        let next = s > 0 ? (pos + 1e-6).rounded(.down) + 1 : (pos - 1e-6).rounded(.up) - 1
        return shift([p], ax, s * Swift.min(abs(w), abs(next - pos)))
    }

    // ---- blocks ----

    func dragFree(_ dx: Double, _ dy: Double) -> Bool {
        let p = piece
        let tc = c0 + dx / cellW, tr = r0 + dy / rowH
        var blocked = false
        for _ in 0..<30 {
            let wc = tc - p.c, wr = tr - p.r
            if abs(wc) < 0.01 && abs(wr) < 0.01 { break }
            var moved = 0.0
            if offGrid(p.c) || offGrid(p.r) {
                // between grid lines: keep going along this axis, or head for the nearest grid line to turn
                let ax: Axis = offGrid(p.c) ? .c : .r, oth = other(ax)
                let wa = ax == .c ? wc : wr, wo = ax == .c ? wr : wc, pos = get(p, ax)
                let turning = abs(wo) > abs(wa) + 0.15 && abs(wo) > 0.3 && canTurn([p], oth, jsSign(wo))
                moved = laneStep(p, ax, turning ? jsRound(pos) : pos + wa)
                if moved == 0 && turning { moved = laneStep(p, ax, pos + wa) }
                if moved != 0 { lastAx = ax }
            } else {
                // on a corner: keep the way it was going while the finger leads that way; turn when it clearly doesn't
                func want(_ a: Axis) -> Double { a == .c ? p.c + wc : p.r + wr }
                func w(_ a: Axis) -> Double { a == .c ? wc : wr }
                var first: Axis
                if let la = lastAx, abs(w(la)) > 0.01,
                   !(abs(w(other(la))) > abs(w(la)) + 0.3 && canTurn([p], other(la), jsSign(w(other(la))))) { first = la }
                else {
                    if Swift.max(abs(wc), abs(wr)) < 0.22 { break }
                    first = abs(wc) >= abs(wr) ? .c : .r
                }
                let second = other(first)
                moved = laneStep(p, first, want(first))
                if moved != 0 { lastAx = first }
                else if abs(w(second)) > 0.05 { moved = laneStep(p, second, want(second)); if moved != 0 { lastAx = second } }
            }
            if abs(moved) < 1e-4 { blocked = abs(wc) > 0.35 || abs(wr) > 0.35; break }
        }
        // a piece that reached a grid line sits exactly on it
        if !offGrid(p.c) { p.c = jsRound(p.c) }
        if !offGrid(p.r) { p.r = jsRound(p.r) }
        return blocked
    }

    // ---- slide ----

    func dragSlide(_ dx: Double, _ dy: Double) -> Bool {
        let p = piece
        let atStart = abs(p.r - r0) < 0.03 && abs(p.c - c0) < 0.03
        if axis == nil || atStart {
            if Swift.max(abs(dx), abs(dy)) < 5 { return false }
            axis = abs(dx) > abs(dy) ? .c : .r
        } else {
            // turn a corner once the jar sits on a grid line and the finger has clearly turned
            let ax = axis!
            let pos = get(p, ax)
            let along = ax == .c ? c0 + dx / cellW - p.c : r0 + dy / rowH - p.r
            let across = ax == .c ? r0 + dy / rowH - p.r : c0 + dx / cellW - p.c
            let newAx = other(ax)
            if abs(pos - jsRound(pos)) < 0.34 && abs(across) > 0.35 && abs(across) > abs(along) + 0.15 &&
                canTurn(pushTrain(p, newAx, jsSign(across)), newAx, jsSign(across)) {
                let d = jsRound(pos) - pos
                if abs(d) > 1e-4 { shift(pushTrain(p, ax, jsSign(d)), ax, d) }
                if !offGrid(get(p, ax)) { set(p, ax, jsRound(get(p, ax))); axis = newAx }
            }
        }
        let ax = axis!
        let target = ax == .c ? c0 + dx / cellW : r0 + dy / rowH
        let want = target - get(p, ax)
        if abs(want) < 1e-4 { return false }
        let train = pushTrain(p, ax, jsSign(want))
        let got = shift(train, ax, want)
        return abs(got - want) > 0.35
    }
}
