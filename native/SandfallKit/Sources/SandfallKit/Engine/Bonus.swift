import Foundation

/// The tilt bonus level: steer one pot at a time along a rail under the picture by leaning the phone; each drinks
/// its own colour. Hit the end of the rail too fast and it breaks. Port of the web's `tiltMode`.
public final class TiltBoard {
    public static let potWidth = 34.0, potMouth = 20.0, breakSpeed = 250.0, edge = 14
    public struct Pot: Equatable { public let c: Int; public let cap: Int; public var got: Int }
    public let engine: EngineConstants
    public let par: Int
    public private(set) var sand: Sand
    var random: SimRandom
    public let total: Int
    public private(set) var queue: [Pot] = []
    public private(set) var pot: Pot?
    /// Position along the rail (grain columns) and speed (columns per second).
    public private(set) var x = 0.0, v = 0.0
    public private(set) var t = 0.0
    public private(set) var done = false, broke = false
    public private(set) var sends = 0, swaps = 0
    var drunk = 0, finished = 0, win = 0, winT = 0.0
    /// The lean, -1 (full left) to 1 (full right).
    public var lean = 0.0
    /// The native app's way (Dan, Dec 2026): the player picks every pot. A full pot leaves the rail and the next
    /// one waits for a tap, and nothing is sent to the back of the line by itself. Off (the web's way, where the next
    /// pot rolls on by itself) for the golden replays.
    public var picks = false
    public private(set) var result: (secs: Int, stars: Int)?

    public init(picture: Picture, level n: Int, par: Int, engine e: EngineConstants, seed: UInt32) {
        engine = e; self.par = par
        random = SimRandom(seed: seed)
        let W = e.GW, H = e.GH
        // sloped corners at the bottom, so sand slides in toward the pot
        let depth = (0..<W).map { x in 2 * max(0, Int((Double(Self.edge) - (Double(min(x, W - 1 - x)) + 0.5)).rounded(.up))) }
        let s = Sand(width: W, height: H, depth: depth, flow: Array(repeating: 0, count: W))
        let ps = picture.size
        var cnt = Array(repeating: 0, count: picture.palette.count), tot = 0
        for y in 0..<H { for x in 0..<W {
            let c = Int(picture.pixels[(y * ps / H) * ps + x * ps / W])
            if s.putGrain(x: x, y: y, colour: c) { cnt[c] += 1; tot += 1 }
        } }
        sand = s; total = tot
        // pots: each colour's sand split into pots of about the same size, in a mixed-up line
        let target = Double(tot) / 11
        var rnd = SimRandom(seed: UInt32(truncatingIfNeeded: n * 31 + 5))
        for (c, k0) in cnt.enumerated() {
            let n = Double(k0), k = max(1, Int(jsRound(n / target)))
            for q in 0..<k { queue.append(Pot(c: c, cap: Int(jsRound(n * Double(q + 1) / Double(k))) - Int(jsRound(n * Double(q) / Double(k))), got: 0)) }
        }
        var i = queue.count - 1
        while i > 0 { let r = Int(rnd.next() * Double(i + 1)); queue.swapAt(i, r); i -= 1 }
        next()
    }

    func next() {
        pot = queue.isEmpty ? nil : queue.removeFirst()
        x = Double(engine.GW) / 2; v = 0; win = 0; winT = 0
    }

    // ---- input ----
    /// Tap the k-th waiting pot: it comes onto the rail and the current one takes its place in line.
    public func swapIn(_ k: Int) {
        guard !done, k < queue.count else { return }
        guard let p = pot else {
            // the rail is empty (picks): the tapped pot comes on in the middle, at rest
            pot = queue.remove(at: k)
            x = Double(engine.GW) / 2; v = 0; win = 0; winT = 0
            return
        }
        pot = queue[k]; queue[k] = p
        v *= 0.3; win = 0; winT = 0; swaps += 1
    }
    /// A pot that can't find its colour goes to the back of the line.
    public func sendBack() {
        guard let p = pot, !done else { return }
        queue.append(p); sends += 1
        if picks { pot = nil; v = 0; win = 0; winT = 0 } else { next() }
    }

    /// One 1/60 s step (the web's labFrame: the mode's tick, then the sand).
    public func step() {
        if !done { t += engine.STEP; tick(engine.STEP) }
        for _ in 0..<engine.SAND_STEPS { sand.step(slip: engine.SLIP, random: &random) }
    }

    func tick(_ dt: Double) {
        if broke { return }
        guard var p = pot else {
            // waiting for a pick: the last scraps still shake loose by themselves
            if picks && Double(total - drunk) <= Double(total) * 0.025 { finished += queue.count; finish() }
            return
        }
        v += lean * 760 * dt
        v *= engine.tiltDrag
        x += v * dt
        let lo = Self.potWidth / 2, hi = Double(engine.GW) - Self.potWidth / 2
        if x < lo || x > hi {
            x = x < lo ? lo : hi
            if abs(v) > Self.breakSpeed { broke = true; done = true; return }
            v = -v * 0.3
        }
        // drink: the pot's mouth over these columns, two passes a tick
        let a = max(0, Int(jsRound(x - Self.potMouth / 2))), b = min(engine.GW - 1, Int(jsRound(x + Self.potMouth / 2)))
        var n = 0
        for _ in 0..<2 { n += sand.drink(colour: p.c, got: &p.got, cap: p.cap, a, b, reachUp: engine.REACH_UP, rate: engine.RATE, random: &random) { _ in } }
        pot = p; drunk += n
        // the last scraps shake loose by themselves
        if Double(total - drunk) <= Double(total) * 0.025 { finished += queue.count + 1; finish(); pot = nil; return }
        if p.got >= p.cap {
            finished += 1
            if queue.isEmpty { finish(); pot = nil; return }
            if picks { pot = nil; v = 0; return }
            next()
        }
        if picks { return }
        // a pot that has barely found its colour for a few seconds goes to the back of the line by itself
        win += n; winT += dt
        if winT > 3.5 {
            if win < 60 && !queue.isEmpty { queue.append(pot!); next() }
            win = 0; winT = 0
        }
    }

    func finish() {
        if done { return }
        let secs = Int(jsRound(t)), p2 = Int(jsRound(Double(par) * 1.6))
        result = (secs, secs <= par ? 3 : secs <= p2 ? 2 : 1)
        done = true
    }

    public var stateHash: UInt32 {
        var h = FNV.offset
        h = FNV.add(h, string: jsFixed6(t)); h = FNV.add(h, done ? 1 : 0)
        h = FNV.add(h, broke ? 1 : 0)
        for p in queue { h = FNV.add(h, UInt8(truncatingIfNeeded: p.c)); h = FNV.add(h, u32: UInt32(p.cap)); h = FNV.add(h, u32: UInt32(p.got)) }
        h = FNV.add(h, 0xB0)
        if let p = pot { h = FNV.add(h, UInt8(truncatingIfNeeded: p.c)); h = FNV.add(h, u32: UInt32(p.cap)); h = FNV.add(h, u32: UInt32(p.got)) }
        h = FNV.add(h, string: jsFixed6(x) + "," + jsFixed6(v) + "," + jsFixed6(winT))
        h = FNV.add(h, u32: UInt32(drunk)); h = FNV.add(h, u32: UInt32(sends)); h = FNV.add(h, u32: UInt32(finished)); h = FNV.add(h, u32: UInt32(win))
        return h
    }
}

/// The bonus levels' grid hash: 0xFE floor, 0xFF empty, colour index for sand.
extension Sand {
    public var bonusGridHash: UInt32 {
        var h = FNV.offset
        for i in 0..<cell.count { let g = cell[i]; h = FNV.add(h, wall[i] ? 0xFE : g < 0 ? 0xFF : UInt8(gc[Int(g)])) }
        return h
    }
}

extension FNV {
    public static func add(_ h: UInt32, u32 v: UInt32) -> UInt32 { var h = h; for b in 0..<4 { h = add(h, UInt8(truncatingIfNeeded: v >> (8 * UInt32(b)))) }; return h }
    public static func add(_ h: UInt32, string s: String) -> UInt32 { s.utf8.reduce(h) { add($0, $1) } }
}
