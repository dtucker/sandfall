/// The sand: a grid of cells, one grain at most per cell, row 0 at the top. A port of the web version's `newSand`,
/// `stepSand`, `wake`, `vacate` and `eachInReach`, kept line for line so replays match exactly.
///
/// Grains move at most one cell per step. Only grains that might move are looked at: per-row candidate lists, which
/// the step fills for the next step as grains move and holes open. The order of those lists and of the dice rolls is
/// part of the behaviour, so it follows the JS exactly, duplicates included.
public final class Sand {
    public static let empty: Int32 = -1
    public enum Kind: UInt8 { case sand = 0, rock = 1, gem = 2, rainbow = 3 }

    public let width: Int, height: Int
    /// Grain index per cell, or `empty`.
    public internal(set) var cell: [Int32]
    public internal(set) var wall: [Bool]
    /// The row each column's sand rests on (the floor row: the raised floor never changes).
    public let bot: [Int]
    public let depth: [Int]
    let flow: [Int8]

    // grains, by index
    public internal(set) var gx: [Int32] = [], gy: [Int32] = []
    var gt: [Int32] = []
    public internal(set) var gc: [Int16] = []
    public internal(set) var gkd: [UInt8] = []
    var gpk: [Bool] = []

    var cur: [[Int32]], nxt: [[Int32]]
    public internal(set) var tick: Int32 = 0
    var busy = 0
    var rockN = 0

    public init(width: Int, height: Int, depth: [Int], flow: [Int8]) {
        self.width = width; self.height = height; self.depth = depth; self.flow = flow
        cell = Array(repeating: Sand.empty, count: width * height)
        wall = Array(repeating: false, count: width * height)
        var b = Array(repeating: height - 1, count: width)
        for x in 0..<width {
            b[x] = height - 1 - depth[x]
            for y in (height - depth[x])..<height where y >= 0 { wall[y * width + x] = true }
        }
        bot = b
        cur = Array(repeating: [], count: height)
        nxt = Array(repeating: [], count: height)
    }

    /// A fresh, empty sand with the same floor (the web's `newSand(cols.depth)` at the finish).
    public func emptied() -> Sand { Sand(width: width, height: height, depth: depth, flow: flow) }

    @discardableResult
    public func addGrain(x: Int, y: Int, colour: Int, kind: Kind = .sand) -> Int32 {
        let g = Int32(gx.count)
        gx.append(Int32(x)); gy.append(Int32(y)); gt.append(0); gc.append(Int16(colour)); gkd.append(kind.rawValue); gpk.append(false)
        cell[y * width + x] = g
        if kind == .rock { rockN += 1 }
        return g
    }

    @inline(__always) func free(_ i: Int) -> Bool { cell[i] < 0 && !wall[i] }

    /// A cell just emptied: the grains above it (straight and diagonal) may now fall into it, and the grains beside it
    /// may now tumble. `now` puts them on this step's lists (the web's `S.cur`), otherwise the next step's.
    @inline(__always) func wake(_ x: Int, _ y: Int, now: Bool) {
        for dx in -1...1 {
            let nx = x + dx
            if nx < 0 || nx >= width { continue }
            if y > 0 { let g = cell[(y - 1) * width + nx]; if g >= 0 { if now { cur[y - 1].append(g) } else { nxt[y - 1].append(g) }; busy += 1 } }
            if dx != 0 { let g = cell[y * width + nx]; if g >= 0 { if now { cur[y].append(g) } else { nxt[y].append(g) }; busy += 1 } }
        }
    }

    /// Every grain may move on the next step (the web's `wakeAll`, after an undo), in cell order.
    public func wakeAll() {
        for i in 0..<cell.count { let g = cell[i]; if g >= 0 { nxt[i / width].append(g); busy += 1 } }
    }

    public func vacate(_ x: Int, _ y: Int, now: Bool) { cell[y * width + x] = Sand.empty; wake(x, y, now: now) }

    @inline(__always) private func move(_ g: Int32, to nx: Int) {
        let gi = Int(g), x = Int(gx[gi]), y = Int(gy[gi])
        cell[(y + 1) * width + nx] = g; gx[gi] = Int32(nx); gy[gi] = Int32(y + 1); gt[gi] = tick
        vacate(x, y, now: true)
        nxt[y + 1].append(g); busy += 1
    }

    /// One step of falling (the web's `stepSand`).
    public func step(slip: Double, random rng: inout SimRandom) {
        tick += 1
        swap(&cur, &nxt)
        for y in 0..<height { nxt[y].removeAll(keepingCapacity: true) }
        busy = 0
        let flip = tick & 1 != 0
        let W = width
        let rock = Kind.rock.rawValue
        var y = height - 2
        while y >= 0 {
            // 1. holes get filled: usually by the grain straight above, sometimes a resting neighbour slips in
            var k = 0
            while k < cur[y].count {
                let g = cur[y][k]; k += 1
                let gi = Int(g)
                if gkd[gi] == rock || gt[gi] == tick || Int(gy[gi]) != y || cell[y * W + Int(gx[gi])] != g { continue }
                let x = Int(gx[gi])
                if !free((y + 1) * W + x) { continue }
                if rng.next() < slip {
                    let side = rng.next() < 0.5 ? -1 : 1
                    var slipped = false
                    for pass in 0..<2 {
                        let nx = x + (pass == 0 ? side : -side)
                        if nx < 0 || nx >= W { continue }
                        let n = cell[y * W + nx]
                        if n < 0 { continue }
                        let ni = Int(n)
                        if gpk[ni] || gkd[ni] == rock || gt[ni] == tick || free((y + 1) * W + nx) { continue }
                        cell[(y + 1) * W + x] = n; gx[ni] = Int32(x); gy[ni] = Int32(y + 1); gt[ni] = tick
                        vacate(nx, y, now: true)
                        nxt[y + 1].append(n); busy += 1
                        slipped = true
                        break
                    }
                    if slipped { nxt[y].append(g); busy += 1; continue }
                }
                move(g, to: x)
            }
            // 2. the exposed surface and cliff edges tumble diagonally, only when the cell beside is open too
            k = 0
            while k < cur[y].count {
                let g = cur[y][k]; k += 1
                let gi = Int(g)
                if gpk[gi] || gkd[gi] == rock || gt[gi] == tick || Int(gy[gi]) != y || cell[y * W + Int(gx[gi])] != g { continue }
                let x = Int(gx[gi]), a = flip ? x - 1 : x + 1, b = flip ? x + 1 : x - 1
                if a >= 0 && a < W && free(y * W + a) && free((y + 1) * W + a) { move(g, to: a) }
                else if b >= 0 && b < W && free(y * W + b) && free((y + 1) * W + b) { move(g, to: b) }
            }
            y -= 1
        }
        precondition(rockN == 0, "rocks are retired; port stepRocks before using them")
        // 3. sand resting on open floor creeps one cell toward the nearest opening, every other step
        let yb = height - 1
        if tick & 1 != 0 {
            var plan: [(Int32, Int)] = []
            for g in cur[yb] {
                let gi = Int(g)
                if gpk[gi] || gkd[gi] == rock || gt[gi] == tick || Int(gy[gi]) != yb || cell[yb * W + Int(gx[gi])] != g { continue }
                let dir = Int(flow[Int(gx[gi])])
                if dir == 0 { continue }
                let nx = Int(gx[gi]) + dir
                if nx >= 0 && nx < W && bot[nx] == yb && free(yb * W + nx) { plan.append((g, nx)) }
            }
            for (g, nx) in plan {
                let gi = Int(g)
                if gt[gi] == tick || !free(yb * W + nx) { continue }
                let x = Int(gx[gi])
                cell[yb * W + nx] = g; gx[gi] = Int32(nx); gt[gi] = tick
                vacate(x, yb, now: false)
                nxt[yb].append(g); busy += 1
            }
        } else {
            for g in cur[yb] {
                let gi = Int(g)
                if Int(gy[gi]) == yb && cell[yb * W + Int(gx[gi])] == g && flow[Int(gx[gi])] != 0 { nxt[yb].append(g); busy += 1 }
            }
        }
    }

    /// Puts a new grain in an empty cell and lets it fall (the web's `putGrain`). False if the cell is taken.
    @discardableResult
    public func putGrain(x: Int, y: Int, colour: Int) -> Bool {
        let i = y * width + x
        if cell[i] >= 0 || wall[i] { return false }
        let g = addGrain(x: x, y: y, colour: colour)
        nxt[y].append(g); busy += 1
        return true
    }

    /// Whether anything moved or was woken in the last step (the web's `S.busy`).
    public var isBusy: Bool { busy > 0 }

    /// The web's `drinkSpan` for an opening over columns lo...hi: up to `rate` grains of the colour within reach,
    /// lowest first, ties broken by the dice; grains 2 or more deep come only by chance. `pulled` runs per grain taken.
    func drink(colour c: Int, got: inout Int, cap: Int, _ lo: Int, _ hi: Int, reachUp: Int, rate: Int,
               random: inout SimRandom, pulled: (Int32) -> Void) -> Int {
        if got >= cap { return 0 }
        var found: [(k: Int, r: Double, x: Int, y: Int, order: Int)] = []
        eachInReach(lo, hi, reach: reachUp) { g, x, y, k in
            if gkd[Int(g)] == Kind.sand.rawValue && Int(gc[Int(g)]) == c { found.append((k, 0, x, y, found.count)) }
        }
        if found.isEmpty { return 0 }
        for n in found.indices { found[n].r = random.next() }
        // JS sorts stably by depth, then by the roll
        found.sort { a, b in a.k != b.k ? a.k < b.k : a.r != b.r ? a.r < b.r : a.order < b.order }
        var pulls = 0
        for f in found {
            if pulls >= rate || got >= cap { break }
            if f.k >= 2 {
                let q = 1 - Double(f.k) / Double(reachUp)
                if random.next() > q * q { continue }
            }
            let g = cell[f.y * width + f.x]
            vacate(f.x, f.y, now: false)
            got += 1; pulls += 1
            pulled(g)
        }
        return pulls
    }

    /// Every grain an opening over columns lo...hi can reach, from the bottom up to `reach` cells; a rock stops a column.
    @inline(__always) func eachInReach(_ lo: Int, _ hi: Int, reach: Int, _ fn: (_ g: Int32, _ x: Int, _ y: Int, _ k: Int) -> Void) {
        if lo > hi { return }
        for x in lo...hi {
            var k = 0
            while k < reach {
                let y = bot[x] - k
                if y < 0 { break }
                let g = cell[y * width + x]
                k += 1
                if g < 0 { continue }
                if gkd[Int(g)] == Kind.rock.rawValue { break }
                fn(g, x, y, k - 1)
            }
        }
    }
}
