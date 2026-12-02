import Foundation

/// A jar (or pot) in play. A class because the web version moves the same jar between lines, the boarding slot and
/// the belt, and finds it by identity.
public final class PlayJar {
    /// Its place in the level's start order (`Level.jars`); the golden hashes number jars by it.
    public let index: Int
    public var c: Int
    public let cap: Int
    public let type: String
    public var got = 0
    /// Position along the belt, in sand columns.
    public var x: Double = 0
    /// Grains taken this trip round the belt.
    var drank = 0
    /// The line it came from and goes back to. (An undo forgets it, as on the web: the jar then goes back to the
    /// shortest line.)
    var home: Int?
    /// A pot's cells (blocks levels).
    public let cells: [[Int]]?
    init(index: Int, jar: Jar, home: Int?, cells: [[Int]]? = nil) { self.index = index; c = jar.c; cap = jar.cap; type = jar.type; self.home = home; self.cells = cells }
    init(copy j: PlayJar, keepHome: Bool) { index = j.index; c = j.c; cap = j.cap; type = j.type; got = j.got; x = j.x; cells = j.cells; home = keepHome ? j.home : nil }
}

/// A piece in a tray: a jar (slide), a shaped pot (blocks) or a plain block. Positions are in tray cells and can
/// be fractional while dragged.
public final class PlayPiece {
    /// Its place in the level's start order (`Tray.pieces`).
    public let index: Int
    public let cells: [[Int]]
    public let jar: PlayJar?
    public var r: Double, c: Double
    public var isShape: Bool { jar?.type == "shape" }
    init(index: Int, piece: TrayPiece, jar: PlayJar?) { self.index = index; cells = piece.cells; self.jar = jar; r = piece.r; c = piece.c }
    init(index: Int, cells: [[Int]], jar: PlayJar?, r: Double, c: Double) { self.index = index; self.cells = cells; self.jar = jar; self.r = r; self.c = c }
}

/// One level being played: the sand, the jars, and the rules that move sand into jars. Port of the web version's
/// `startLevel` (from exported data), `tick`, `beltStep`, `drinkSpan`, `retireDeadJars`, `sweepScraps`, `startFinish`.
/// No drawing, sound or timing here: one `tick()` is one 1/60 s game step.
public final class Board {
    public let level: Level
    public let engine: EngineConstants
    public private(set) var sand: Sand
    public private(set) var random: SimRandom
    public let colours: Int

    public private(set) var queues: [[PlayJar]] = []
    public private(set) var pending: [PlayJar] = []
    public private(set) var belt: [PlayJar] = []
    /// Tray levels: the pieces still in the tray, and every piece in start order.
    public private(set) var pieces: [PlayPiece] = []
    public let startPieces: [PlayPiece]
    /// Tray levels hold their sand until the player first moves a piece.
    public private(set) var sandHeld: Bool
    public let jarCount: Int
    /// How many jars can ride or wait to board at once.
    public let slots: Int

    public private(set) var remaining = 0
    public let totalGrains: Int
    public private(set) var remC: [Int]
    let colTotal: [Int]
    public private(set) var finishing = false
    var scrapT = 0
    public private(set) var ticks = 0
    /// Jars sent (belt) and moves made (trays): what par counts.
    public private(set) var jarsUsed = 0
    public private(set) var moves = 0
    /// Undo history: the 200 most recent states before each jar sent or piece moved.
    public private(set) var history: [Snapshot] = []
    public static let historyLimit = 200

    // belt geometry, as the web computes it
    private let speedStep: Double

    /// What the renderer hears about (the web's `EV`). Watching never changes the game: the hooks run after the
    /// engine has decided, and replays match with or without them.
    public var events = BoardEvents()

    public init(level: Level, picture: Picture, engine e: EngineConstants, seed: UInt32) {
        precondition(level.mode == .belt || level.mode == .slide || level.mode == .blocks, "pour and tilt are their own scenes (N5)")
        self.level = level; engine = e
        random = SimRandom(seed: seed)
        let floor = level.mode == .slide || level.mode == .blocks ? (e.floor.tray, e.flow.tray) : (e.floor.belt, e.flow.belt)
        let s = Sand(width: e.GW, height: e.GH, depth: floor.0, flow: floor.1.map { Int8($0) })
        let grid = StartGrid(picture: picture, floorDepth: floor.0, width: e.GW, height: e.GH)
        var counts = Array(repeating: 0, count: picture.palette.count)
        for y in 0..<e.GH { for x in 0..<e.GW {
            let v = grid.cells[y * e.GW + x]
            if v < 0xF0 { s.addGrain(x: x, y: y, colour: Int(v)); counts[Int(v)] += 1 }
        } }
        sand = s
        colours = picture.palette.count
        remC = counts; colTotal = counts
        remaining = counts.reduce(0, +); totalGrains = remaining
        var i = 0
        if let belt = level.belt {
            slots = belt.slots
            queues = belt.lines.enumerated().map { qi, line in line.map { defer { i += 1 }; return PlayJar(index: i, jar: $0, home: qi) } }
            startPieces = []
            sandHeld = false
        } else {
            slots = 0
            startPieces = level.tray!.pieces.enumerated().map { k, p in
                var jar: PlayJar? = nil
                if let j = p.jar { jar = PlayJar(index: i, jar: j, home: -1, cells: p.cells); i += 1 }
                return PlayPiece(index: k, piece: p, jar: jar)
            }
            pieces = startPieces
            sandHeld = true
        }
        jarCount = i
        speedStep = e.SPEED * e.STEP
    }

    // ---- player actions ----

    /// Tap the front jar of line q: it waits to board the belt. Ignored if the line is empty or the belt is full.
    @discardableResult
    public func place(_ q: Int) -> Bool {
        guard q < queues.count, !queues[q].isEmpty else { return false }
        if belt.count + pending.count >= slots { return false }
        pushHistory(snapshot())
        pending.append(queues[q].removeFirst())
        jarsUsed += 1
        return true
    }

    /// Pieces gliding to where a drag let them go (the web's snapAnim): piece -> (row, column).
    public private(set) var snapping: [(piece: PlayPiece, r: Double, c: Double)] = []

    /// Start pieces gliding to their snap spots (from `TrayDrag.end`); the sand starts flowing.
    func snap(_ targets: [(PlayPiece, Double, Double)]) {
        snapping = targets.map { (piece: $0.0, r: $0.1, c: $0.2) }
        sandHeld = false
    }

    /// Jump gliding pieces to their spots now (the web's `finishSnap`, used when a new drag starts mid-glide).
    public func finishSnap() {
        for s in snapping { s.piece.r = s.r; s.piece.c = s.c }
        snapping = []
    }

    /// Let the tray's sand flow (it's held until the first move).
    public func releaseSand() { sandHeld = false }

    /// Put a tray piece at (r, c), as the end of a drag does; the sand starts flowing. (The drag itself, with its
    /// pushing and snapping, is `Tray`.)
    public func setPiece(_ p: PlayPiece, r: Double, c: Double) {
        p.r = r; p.c = c
        sandHeld = false
    }

    // ---- the game step ----

    public var won: Bool { finishing }

    public func tick() {
        ticks += 1
        let p = level.mode == .belt ? beltStep() : sandHeld ? 0 : trayStep()
        if p != 0 { remaining -= p }
        if Double(remaining) > Double(totalGrains) * 0.01 { retireDeadJars(); sweepScraps() }
        else if !finishing { startFinish() }
        for _ in 0..<engine.SAND_STEPS { sand.step(slip: engine.SLIP, random: &random) }
        // pieces glide to their snap spots at 9 cells a second
        if !snapping.isEmpty {
            let sp = engine.STEP * 9
            for s in snapping {
                let p = s.piece
                p.r += max(-sp, min(sp, s.r - p.r)); if abs(s.r - p.r) < 1e-4 { p.r = s.r }
                p.c += max(-sp, min(sp, s.c - p.c)); if abs(s.c - p.c) < 1e-4 { p.c = s.c }
            }
            if snapping.allSatisfy({ $0.piece.r == $0.r && $0.piece.c == $0.c }) { snapping = [] }
        }
    }

    func beltWidth(_ t: String) -> Double { engine.JC * engine.types[t]!.bw }

    func beltStep() -> Int {
        let e = engine
        if let nj = pending.first {
            let nh = beltWidth(nj.type) / 2
            let blocked = belt.contains { j in
                let need = beltWidth(j.type) / 2 + nh + e.GAP
                let d = jsMod(j.x - e.ENTRY, e.LOOP)
                return d < need || e.LOOP - d < need
            }
            if !blocked { let j = pending.removeFirst(); j.x = e.ENTRY; belt.append(j); events.boarded?(j) }
        }
        var pulls = 0
        var i = 0
        while i < belt.count {
            let j = belt[i]
            j.x += e.SPEED * e.STEP
            if j.x >= e.ENTRY + e.LOOP {
                j.x -= e.LOOP
                // a whole trip that barely found its colour: back to the end of its line
                if Double(j.drank) < max(20, Double(j.cap) * 0.04) {
                    belt.remove(at: i)
                    j.drank = 0
                    var qi = j.home ?? -1
                    if qi < 0 || qi >= queues.count { qi = queues.indices.reduce(0) { queues[$1].count < queues[$0].count ? $1 : $0 } }
                    j.home = qi
                    queues[qi].append(j)
                    events.sentBack?(j)
                    continue
                }
                j.drank = 0
                events.wrapped?(j)
            }
            let t = e.types[j.type]!, boxW = beltWidth(j.type)
            for f in t.necks ?? [0] {
                let cx = j.x + f * boxW, half = t.mouth * boxW / 2
                let lo = max(0, Int((cx - half - 0.5).rounded(.up))), hi = min(e.GW - 1, Int((cx + half - 0.5).rounded(.down)))
                if lo <= hi { pulls += drink(j, lo, hi) }
            }
            if j.got >= j.cap { belt.remove(at: i); events.done?(j); continue }
            i += 1
        }
        return pulls
    }

    /// A tray jar pressed against the top edge (r within TOUCH) drinks the sand above its openings.
    func trayStep() -> Int {
        var pulls = 0, i = 0
        while i < pieces.count {
            let p = pieces[i]
            guard let j = p.jar, p.r <= engine.TOUCH else { i += 1; continue }
            for (lo, hi) in spans(p) where lo <= hi { pulls += drink(j, lo, hi) }
            if j.got >= j.cap { pieces.remove(at: i); events.done?(j); continue }
            i += 1
        }
        return pulls
    }

    /// Sand columns under each of a tray piece's openings, from its exact position (the web's `jarSpans`).
    public func spans(_ p: PlayPiece) -> [(Int, Int)] {
        let e = engine, CW = Double(e.GW) / Double(e.GC)
        guard let j = p.jar else { return [] }
        if j.type == "shape" {
            // a pot drinks across every column it spans
            let w = Double(p.cells.map { $0[1] }.max()! + 1)
            return [spanOf((p.c + w / 2) * CW, w * CW / 2)]
        }
        let cx = (p.c + Double(e.types[j.type]!.cw) / 2) * CW
        return e.trayOpenings[j.type]!.map { spanOf(cx + $0[0], $0[1]) }
    }

    func spanOf(_ cx: Double, _ half: Double) -> (Int, Int) {
        (max(0, Int((cx - half - 0.5).rounded(.up))), min(engine.GW - 1, Int((cx + half - 0.5).rounded(.down))))
    }

    /// The web's `drinkSpan`: up to RATE grains of the jar's colour within reach of an opening over columns lo...hi,
    /// lowest first, ties broken by the dice; deeper grains come only by chance.
    func drink(_ j: PlayJar, _ lo: Int, _ hi: Int) -> Int {
        var got = j.got
        var took: [Int32] = []
        let n = sand.drink(colour: j.c, got: &got, cap: j.cap, lo, hi, reachUp: engine.REACH_UP, rate: engine.RATE, random: &random) { g in
            j.drank += 1
            self.remC[j.c] -= 1
            if self.events.pulled != nil { took.append(g) }
        }
        j.got = got
        if let pulled = events.pulled { for g in took { pulled(j, g) } }
        return n
    }

    func retireDeadJars() {
        let dead = { (j: PlayJar) in j.c >= 0 && self.remC[j.c] == 0 }
        var i = belt.count - 1
        while i >= 0 { if dead(belt[i]) { events.done?(belt.remove(at: i)) }; i -= 1 }
        pending.removeAll(where: dead)
        for q in queues.indices { queues[q].removeAll(where: dead) }
        i = pieces.count - 1
        while i >= 0 { if let j = pieces[i].jar, dead(j) { pieces.remove(at: i); events.done?(j) }; i -= 1 }
    }

    /// The last few grains of a colour fly into that colour's jars already riding, if they have room for all of them.
    func sweepScraps() {
        scrapT = (scrapT + 1) % 20
        if scrapT != 0 { return }
        let live = belt + pieces.filter { $0.jar != nil && ($0.r <= engine.TOUCH || $0.isShape) }.map { $0.jar! }
        let s = sand, W = s.width
        for c in 0..<remC.count {
            let n = remC[c]
            if n == 0 || Double(n) > max(60, Double(colTotal[c]) * 0.03) { continue }
            let js = live.filter { $0.c == c }
            let room = js.reduce(0) { $0 + $1.cap - $1.got }
            if room < n { continue }
            var k = 0
            for i in 0..<s.cell.count {
                let g = s.cell[i]
                if g < 0 || s.gkd[Int(g)] != Sand.Kind.sand.rawValue || Int(s.gc[Int(g)]) != c { continue }
                while k < js.count && js[k].got >= js[k].cap { k += 1 }
                if k >= js.count { continue }
                events.swept?(js[k], g)
                s.vacate(i % W, i / W, now: false)
                js[k].got += 1; remaining -= 1; remC[c] -= 1
            }
            // pots that just filled leave the tray
            var i = pieces.count - 1
            while i >= 0 { if let j = pieces[i].jar, j.got >= j.cap { pieces.remove(at: i); events.done?(j) }; i -= 1 }
        }
    }

    func startFinish() {
        finishing = true
        events.finishing?(belt + pieces.compactMap(\.jar), sand)
        sand = sand.emptied()
        belt = []; pending = []
        queues = queues.map { _ in [] }
        pieces = pieces.filter { $0.jar == nil }
    }

    // ---- undo (the web's snapshot / restore / pushHistory / undo) ----

    /// A packed copy of everything a move can change. Grains keep only their place and colour; jars are copied.
    public struct Snapshot {
        let cells: [UInt8]   // 0xFF empty, else kind << 4 | colour
        let queues: [[PlayJar]], pending: [PlayJar], belt: [PlayJar]
        let pieces: [(index: Int, cells: [[Int]], r: Double, c: Double, jar: PlayJar?)]
        let jarsUsed: Int, moves: Int
    }

    public func snapshot() -> Snapshot {
        let s = sand
        var cells = [UInt8](repeating: 0xFF, count: s.cell.count)
        for i in 0..<s.cell.count { let g = s.cell[i]; if g >= 0 { cells[i] = s.gkd[Int(g)] << 4 | UInt8(s.gc[Int(g)]) } }
        let copy = { (j: PlayJar) in PlayJar(copy: j, keepHome: false) }
        return Snapshot(cells: cells, queues: queues.map { $0.map(copy) }, pending: pending.map(copy), belt: belt.map(copy),
                        pieces: pieces.map { (index: $0.index, cells: $0.cells, r: $0.r, c: $0.c, jar: $0.jar.map(copy)) },
                        jarsUsed: jarsUsed, moves: moves)
    }

    func pushHistory(_ sn: Snapshot) {
        history.append(sn)
        if history.count > Self.historyLimit { history.removeFirst() }
    }

    /// Put the state back as it was. As on the web: the sand is rebuilt and every grain may move again, grains
    /// left are recounted from the sand, the finish is cancelled, and the dice carry on.
    public func restore(_ sn: Snapshot) {
        let s = sand.emptied()
        for i in 0..<sn.cells.count where sn.cells[i] != 0xFF {
            let v = sn.cells[i]
            s.addGrain(x: i % s.width, y: i / s.width, colour: Int(v & 15), kind: Sand.Kind(rawValue: v >> 4)!)
        }
        s.wakeAll()
        sand = s
        let copy = { (j: PlayJar) in PlayJar(copy: j, keepHome: false) }
        queues = sn.queues.map { $0.map(copy) }; pending = sn.pending.map(copy); belt = sn.belt.map(copy)
        pieces = sn.pieces.map { PlayPiece(index: $0.index, cells: $0.cells, jar: $0.jar.map(copy), r: $0.r, c: $0.c) }
        jarsUsed = sn.jarsUsed; moves = sn.moves
        recount()
        finishing = false
        snapping = []
    }

    /// Undo the last jar sent or piece moved. Returns false if there's nothing to undo.
    @discardableResult
    public func undo() -> Bool {
        guard let sn = history.popLast() else { return false }
        restore(sn)
        return true
    }

    /// A drag moved something: count the move and remember the state from before it (TrayDrag calls this once).
    func noteMove(before sn: Snapshot) { pushHistory(sn); moves += 1 }

    func recount() {
        remC = Array(repeating: 0, count: colours)
        let s = sand
        for g in s.cell where g >= 0 && s.gkd[Int(g)] == Sand.Kind.sand.rawValue { remC[Int(s.gc[Int(g)])] += 1 }
        remaining = remC.reduce(0, +)
    }

    /// The piece standing in for start-piece k now (an undo replaces the piece objects).
    public func piece(startIndex k: Int) -> PlayPiece? { pieces.first { $0.index == k } }

    // ---- state hashes (docs/DATA.md, "Golden fixtures") ----

    public var gridHash: UInt32 {
        let s = sand
        var h = FNV.offset
        for i in 0..<s.cell.count {
            let g = s.cell[i]
            let v: UInt8 = s.wall[i] ? 0xFE : g < 0 ? 0xFF : s.gkd[Int(g)] == 0 ? UInt8(s.gc[Int(g)]) : 0xF0 + s.gkd[Int(g)]
            h = FNV.add(h, v)
        }
        return h
    }

    public var jarHash: UInt32 {
        var got = Array(repeating: UInt32.max, count: jarCount)
        for j in queues.joined() { got[j.index] = UInt32(j.got) }
        for j in pending { got[j.index] = UInt32(j.got) }
        for j in belt { got[j.index] = UInt32(j.got) }
        for p in pieces { if let j = p.jar { got[j.index] = UInt32(j.got) } }
        var h = FNV.offset
        for v in got { for b in 0..<4 { h = FNV.add(h, UInt8(truncatingIfNeeded: v >> (8 * UInt32(b)))) } }
        for q in queues { h = FNV.add(h, 0xA0); for j in q { h = FNV.add(h, UInt8(truncatingIfNeeded: j.index)) } }
        h = FNV.add(h, 0xA1); for j in pending { h = FNV.add(h, UInt8(truncatingIfNeeded: j.index)) }
        h = FNV.add(h, 0xA2)
        for j in belt {
            h = FNV.add(h, UInt8(truncatingIfNeeded: j.index))
            for ch in jsFixed6(j.x).utf8 { h = FNV.add(h, ch) }
        }
        h = FNV.add(h, 0xA3)
        for p in pieces {
            h = FNV.add(h, UInt8(truncatingIfNeeded: p.index))
            for ch in (jsFixed6(p.r) + "," + jsFixed6(p.c)).utf8 { h = FNV.add(h, ch) }
        }
        return h
    }
}

/// JS `%` (truncated remainder) folded into [0, m), as the web's `mod`.
@inline(__always) func jsMod(_ a: Double, _ m: Double) -> Double { (a.truncatingRemainder(dividingBy: m) + m).truncatingRemainder(dividingBy: m) }

/// JS `x.toFixed(6)` for the belt positions the hashes use.
func jsFixed6(_ x: Double) -> String { String(format: "%.6f", x) }

/// The renderer's hooks into a `Board` (the web's `EV`). Grain ids stay valid (place, colour) during the call.
public struct BoardEvents {
    /// A jar drank a grain (already counted in `got`).
    public var pulled: ((PlayJar, Int32) -> Void)?
    /// One of a colour's last scattered grains flies into a jar (`sweepScraps`), before it leaves the sand.
    public var swept: ((PlayJar, Int32) -> Void)?
    /// A waiting jar got onto the belt; one came round the loop; one went back to the end of its line.
    public var boarded: ((PlayJar) -> Void)?
    public var wrapped: ((PlayJar) -> Void)?
    public var sentBack: ((PlayJar) -> Void)?
    /// A jar or pot left play: full, or its colour is all gone.
    public var done: ((PlayJar) -> Void)?
    /// The last 1% is left: the jars still in play, and the sand as it was just before it's cleared.
    public var finishing: (([PlayJar], Sand) -> Void)?
    public init() {}
}
