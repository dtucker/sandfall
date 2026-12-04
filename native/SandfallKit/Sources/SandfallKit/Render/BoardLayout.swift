import Foundation

/// Where everything on a belt, slide or blocks board goes, in points: the web version's `dims` and `layout`, line
/// for line (checked against Golden/layout.json from tools/export/board.js). Plain numbers, no UIKit, so the
/// renderer and the touch code share one source of truth and the tests run on Linux.
public struct BoardLayout: Sendable, Equatable {
    public let mode: Mode
    /// Board width and height. The board is never wider than `maxW` (720, the web's cap; the iPad passes more) and shrinks (narrower, centred) when the room is
    /// too short even with the jars squashed to 85%.
    public let W: Double, H: Double
    /// How much the jar area was squashed to fit (0.85...1).
    public let k: Double
    public let pad: Double, top: Double
    /// The picture's side, and one grain's size.
    public let P: Double, gs: Double
    public var picX: Double { pad }
    public var picY: Double { top }
    /// A standard jar's drawing box.
    public let jw: Double, jh: Double
    /// The drain grate under the picture.
    public let drainY: Double

    // trays (slide, blocks)
    public let rows: Int, cols: Int
    public let gridTop: Double, rowH: Double, cellW: Double

    // belt
    public let lines: Int, slots: Int
    public let slotTop: Double, railY: Double, qTop: Double, qRows: Int

    /// Scale of the jars waiting behind the front of each line.
    public static let QS = 0.72
    static let KMIN = 0.85

    public init(level: Level, engine e: EngineConstants, availW: Double, availH: Double, maxW: Double = 720) {
        let spec = Spec(level: level, engine: e)
        let num = { (v: Double, d: Double) in v > 0 ? v : d }
        let aw = num(availW, 360), ah = num(availH, 600)
        var W = (min(aw, maxW)).rounded(.down), k = 1.0
        let fit = { (W: Double, k: Double) in spec.dims(W, k).H <= ah + 0.5 }
        if !fit(W, 1) {
            let h1 = spec.dims(W, 1), h0 = spec.dims(W, Self.KMIN)
            k = h1.H == h0.H ? 1 : max(Self.KMIN, 1 - (1 - Self.KMIN) * (h1.H - ah) / (h1.H - h0.H))
            if !fit(W, k) {
                k = Self.KMIN
                // big rooms (iPad) step faster, then finish in 2-pt steps as the web does
                while W > 240 && !fit(W - 40, k) { W -= 40 }
                while W > 200 && !fit(W, k) { W -= 2 }
            }
        }
        W = max(200, W)
        let d = spec.dims(W, k)
        mode = level.mode
        self.W = W; H = d.H; self.k = k; pad = d.pad; top = d.top; P = d.P; gs = d.P / Double(e.GW)
        jw = d.jw; jh = d.jh; drainY = d.drainY
        rows = spec.rows; cols = spec.cols; gridTop = d.gridTop; rowH = d.rowH; cellW = d.cellW
        lines = spec.lines; slots = spec.slots; slotTop = d.slotTop; railY = d.railY; qTop = d.qTop; qRows = d.qRows
    }

    public var isTray: Bool { mode == .slide || mode == .blocks }

    // ---- belt ----

    /// Height of line row r below the front (`qRowY`).
    public func qRowY(_ r: Int) -> Double { Self.qRowY(jh, r) }
    static func qRowY(_ jh: Double, _ r: Int) -> Double { r <= 0 ? 0 : (jh + 9) + Double(r - 1) * (jh * QS + 7) }
    /// A waiting jar's scale at height y (`qScale`): 1 at the front, QS from the second row down.
    public func qScale(_ y: Double) -> Double {
        let d = y - qTop, r1 = qRowY(1)
        return d <= 0 ? 1 : d >= r1 ? Self.QS : 1 - (1 - Self.QS) * d / r1
    }
    /// Centre line of line q (`qX`).
    public func qX(_ q: Int) -> Double { W * (Double(q) + 0.5) / Double(max(1, lines)) }
    /// Where a jar waiting at row r of line q is drawn: centre x, top y.
    public func queueSpot(line q: Int, row r: Int) -> (x: Double, y: Double) { (qX(q), qTop + qRowY(min(r, qRows))) }
    /// A jar on the belt at sand column x (`beltX`).
    public func beltX(_ x: Double) -> Double { picX + x * gs }

    // ---- jars and trays ----

    /// A jar's drawing box (`jarBox`).
    public func jarBox(_ type: String, engine e: EngineConstants) -> (w: Double, h: Double) {
        let t = e.types[type]!
        let h = mode == .blocks && t.ch == 2 ? jh + rowH : jh * t.bh
        let w = mode != .belt && t.cw == 2 ? 2 * cellW - 6 : jw * t.bw
        return (w, h)
    }
    /// A tray jar's centre x and top y at tray position (r, c) (`setTargets`).
    public func trayJarSpot(r: Double, c: Double, type: String, engine e: EngineConstants) -> (x: Double, y: Double) {
        (picX + (c + Double(e.types[type]!.cw) / 2) * cellW, gridTop + r * rowH + (rowH - jh) / 2)
    }
    /// Top left of a tray piece's cell (0, 0) at (r, c): pots use it as is, stones sit 2 pt higher.
    public func trayOrigin(r: Double, c: Double) -> (x: Double, y: Double) { (picX + c * cellW, gridTop + r * rowH) }

    // ---- the web's dims() for one mode ----

    struct Dims { var pad = 0.0, top = 0.0, P = 0.0, jw = 0.0, jh = 0.0, drainY = 0.0, gridTop = 0.0, rowH = 0.0, cellW = 0.0
        var slotTop = 0.0, railY = 0.0, qTop = 0.0, qRows = 3, H = 0.0 }

    struct Spec {
        let mode: Mode, GW: Double, JC: Double, rows: Int, cols: Int, lines: Int, slots: Int
        init(level: Level, engine e: EngineConstants) {
            mode = level.mode; GW = Double(e.GW); JC = e.JC
            rows = level.tray?.rows ?? 0; cols = level.tray?.cols ?? e.GC
            lines = level.belt?.lines.count ?? 0; slots = level.belt?.slots ?? 0
        }
        func dims(_ W: Double, _ k: Double, qRows: Int = 3) -> Dims {
            var d = Dims()
            d.pad = W < 600 ? 0 : (W * 0.045).rounded(.toNearestOrAwayFromZero)
            d.top = W < 600 ? 4 : d.pad
            d.P = W - 2 * d.pad
            let jw = JC * d.P / GW
            let jh = jw * 1.32 * k
            d.drainY = d.top + d.P + 6
            if mode != .belt {
                let GC = Double(cols)
                d.cellW = d.P / GC
                let rowH0 = d.cellW * 1.08
                d.rowH = rowH0 * k; d.gridTop = d.drainY + 8
                // a tray jar's width is pinned to the geometry the levels were checked at
                let P0: Double = {
                    switch (mode, rows) {
                    case (.slide, 3): 363
                    case (.slide, 4): 328
                    case (.blocks, 5): 298
                    case (.blocks, 6): 273
                    default: 320
                    }
                }()
                d.jh = d.rowH - 8
                d.jw = min(jw, (1.08 * P0 / GC - 8) / 1.32 * d.P / P0)
                d.H = d.gridTop + Double(rows) * d.rowH + 8
                return d
            }
            d.jw = jw; d.jh = jh
            d.slotTop = d.drainY + W * 0.04
            d.railY = d.slotTop + jh
            d.qTop = d.railY + 34
            d.qRows = qRows
            d.H = d.qTop + BoardLayout.qRowY(jh, qRows) + 22
            return d
        }
    }
}
