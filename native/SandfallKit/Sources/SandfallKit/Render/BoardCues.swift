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
