import Foundation

/// The pour bonus level: build the picture by pouring coloured sand into an empty glass. Port of the web's `pourMode`.
public final class PourBoard {
    public static let top = 36           // headroom over the picture (POUR_TOP)
    public let engine: EngineConstants
    public let picture: Picture
    public private(set) var sand: Sand
    var random: SimRandom
    /// The picture to match: colour index per cell, -1 in the headroom.
    public let target: [Int8]
    /// Grains of each colour still to pour.
    public private(set) var left: [Int]
    public let total: Int
    /// The colour in the spout, or -1 when none is picked.
    public private(set) var selected: Int
    public private(set) var pouring = false
    public private(set) var spout: Double
    public private(set) var t = 0.0
    public private(set) var done = false
    var quiet = 0
    /// Set when the level ends: how much of the picture matches (0-1) and the stars.
    public private(set) var result: (score: Double, stars: Int)?

    public init(picture: Picture, engine e: EngineConstants, seed: UInt32) {
        engine = e; self.picture = picture
        random = SimRandom(seed: seed)
        sand = Sand(width: e.GW, height: e.GH, depth: Array(repeating: 0, count: e.GW), flow: Array(repeating: 0, count: e.GW))
        let n = picture.size, H = e.GH - Self.top
        var T = [Int8](repeating: -1, count: e.GW * e.GH), l = Array(repeating: 0, count: picture.palette.count)
        for y in Self.top..<e.GH { for x in 0..<e.GW {
            let c = Int(picture.pixels[((y - Self.top) * n / H) * n + x * n / e.GW])
            T[y * e.GW + x] = Int8(c); l[c] += 1
        } }
        target = T; left = l; total = l.reduce(0, +)
        selected = Int(picture.pixels[(n - 1) * n])
        spout = Double(e.GW) / 2
    }

    // ---- input ----
    public func select(_ c: Int) { if !done && left[c] > 0 { selected = c } }
    public func down(x: Double) { pouring = true; spout = x }
    public func move(x: Double) { spout = x }
    public func up() { pouring = false }
    /// The poke stick dragged from a to b (grid units): along its path each grain trades colours with the one three
    /// cells above it.
    public func poke(from a: (x: Double, y: Double), to b: (x: Double, y: Double)) {
        let W = engine.GW, H = engine.GH, s = sand
        let steps = max(1, Int(hypot(b.x - a.x, b.y - a.y).rounded(.up)))
        for k in 0...steps {
            let x = Int(jsRound(a.x + (b.x - a.x) * Double(k) / Double(steps))), y = Int(jsRound(a.y + (b.y - a.y) * Double(k) / Double(steps)))
            for dx in -1...1 {
                let gx = x + dx
                if gx < 0 || gx >= W || y < 3 || y >= H { continue }
                let lo = s.cell[y * W + gx], hi = s.cell[(y - 3) * W + gx]
                if lo >= 0 && hi >= 0 { let c = s.gc[Int(lo)]; s.gc[Int(lo)] = s.gc[Int(hi)]; s.gc[Int(hi)] = c }
            }
        }
    }
    /// "Done": score it now.
    public func finish() {
        if done { return }
        let sc = score
        result = (sc, sc >= 0.84 ? 3 : sc >= 0.7 ? 2 : 1)
        done = true
    }

    public var score: Double {
        var hit = 0, n = 0
        for i in 0..<target.count where target[i] >= 0 {
            n += 1
            let g = sand.cell[i]
            if g >= 0 && Int(sand.gc[Int(g)]) == Int(target[i]) { hit += 1 }
        }
        return Double(hit) / Double(n)
    }

    /// One 1/60 s step (the web's labFrame: the mode's tick, then the sand).
    public func step() {
        if !done { t += engine.STEP; tick() }
        for _ in 0..<engine.SAND_STEPS { sand.step(slip: engine.SLIP, random: &random) }
    }

    func tick() {
        if pouring && selected >= 0 && left[selected] > 0 {
            var n = 0
            while n < 14 && left[selected] > 0 {
                let x = max(0, min(engine.GW - 1, Int(jsRound(spout + (random.next() * 7 - 3)))))
                if sand.putGrain(x: x, y: 0, colour: selected) { left[selected] -= 1 } else { break }
                n += 1
            }
            // an empty colour stays empty: the player picks the next one
            if left[selected] <= 0 { selected = -1; pouring = false }
        }
        // all the sand is in and has settled: score it
        let out = left.allSatisfy { $0 <= 0 }
        quiet = out && !sand.isBusy ? quiet + 1 : 0
        if quiet > 40 { finish() }
    }

    public var stateHash: UInt32 {
        var h = FNV.offset
        h = FNV.add(h, string: jsFixed6(t)); h = FNV.add(h, done ? 1 : 0)
        for v in left { h = FNV.add(h, u32: UInt32(truncatingIfNeeded: v)) }
        h = FNV.add(h, u32: UInt32(truncatingIfNeeded: selected)); h = FNV.add(h, pouring ? 1 : 0)
        h = FNV.add(h, string: jsFixed6(spout)); h = FNV.add(h, u32: UInt32(quiet))
        return h
    }
}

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
