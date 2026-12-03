import Foundation

/// What the board shows the player about the sand, worked out from the engine's state: the colour waiting over each
/// tray space, and which jars are drinking right now. Read-only; nothing here touches the dice.
extension Board {
    /// The colour most likely to come out over tray space k next (`swatchColor`): grains within reach of the
    /// space's middle seven columns, weighted by how likely each is to be pulled. -1 when there's none.
    public func swatchColour(space k: Int) -> Int {
        let CW = Double(engine.GW) / Double(engine.GC), c0 = Int(((Double(k) + 0.5) * CW).rounded(.down))
        var cnt = [Double](repeating: 0, count: colours)
        var any = [Bool](repeating: false, count: colours)
        let reach = engine.REACH_UP
        sand.eachInReach(max(0, c0 - 3), min(engine.GW - 1, c0 + 3), reach: reach) { g, _, _, depth in
            let gi = Int(g)
            guard sand.gkd[gi] == Sand.Kind.sand.rawValue else { return }
            let c = Int(sand.gc[gi])
            cnt[c] += depth < 2 ? 1 : pow(1 - Double(depth) / Double(reach), 2)
            any[c] = true
        }
        // ties go to the lower colour index, as the web's stable sort of ascending keys does
        var best = -1
        for c in 0..<colours where any[c] { if best < 0 || cnt[c] > cnt[best] { best = c } }
        return best
    }

    /// A tray jar against the top edge with sand of its colour in reach: drawn with a soft glow behind it.
    public func isDrinking(_ p: PlayPiece) -> Bool {
        guard let j = p.jar, !p.isShape, p.r <= engine.TOUCH else { return false }
        var found = false
        for (lo, hi) in spans(p) where lo <= hi && !found {
            sand.eachInReach(lo, hi, reach: engine.REACH_UP) { g, _, _, _ in
                let gi = Int(g)
                if !found && sand.gkd[gi] == Sand.Kind.sand.rawValue && Int(sand.gc[gi]) == j.c { found = true }
            }
        }
        return found
    }
}

/// A pointer at a good next move (`computeHint`): on the first level of each kind, until the player moves.
public enum BoardHint: Equatable {
    /// Send the front jar of this belt line.
    case line(Int)
    /// Move this tray piece (its start index) up against the top edge at space `space`.
    case piece(Int, space: Int)
}

extension Board {
    /// Colours an opening could drink right now somewhere along the bottom (`exposedSet`).
    func exposedColours() -> Set<Int> {
        var s = Set<Int>()
        sand.eachInReach(0, engine.GW - 1, reach: engine.REACH_UP) { g, _, _, _ in
            if sand.gkd[Int(g)] == Sand.Kind.sand.rawValue { s.insert(Int(sand.gc[Int(g)])) }
        }
        return s
    }

    public func hint() -> BoardHint? {
        if level.mode == .belt {
            if belt.count + pending.count >= slots { return nil }
            let ex = exposedColours()
            if let q = queues.firstIndex(where: { !$0.isEmpty && ex.contains($0[0].c) }) { return .line(q) }
            if let q = queues.firstIndex(where: { !$0.isEmpty }) { return .line(q) }
            return nil
        }
        let GC = engine.GC
        for k in 0..<GC {
            let w = swatchColour(space: k)
            if w < 0 { continue }
            let top = pieces.first { p in p.cells.contains { abs(p.r + Double($0[0])) < 0.5 && abs(p.c + Double($0[1]) - Double(k)) < 0.5 } }
            if let t = top, let j = t.jar, j.c == w { continue }
            if let want = pieces.first(where: { p in p.jar?.c == w && p !== top && !(p.r < 0.5) }) {
                let width = want.isShape ? (want.cells.map { $0[1] }.max()! + 1) : engine.types[want.jar!.type]!.cw
                return .piece(want.index, space: min(k, GC - width))
            }
        }
        return nil
    }
}
