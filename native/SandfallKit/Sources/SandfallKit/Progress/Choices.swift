import Foundation

/// N24 (Dan, 2026-12-23: "every level you can pick what's next"): no worlds to unlock. After a short guided start,
/// every finished painting is followed by a choice of three, each the next painting of a different room (a world is
/// now a room of the gallery), easiest at the top. A favourite room always has one of the three.
///
/// Save keys (the app's own; the web lab doesn't know them): `sandfall-picks` (the three on offer, kept until one is
/// played, so a relaunch shows the same choice), `sandfall-favRoom` (the favourite room, or missing).
extension GameProgress {
    /// The guided start: belt, tray, shaped pots, a second tray, the level that teaches hold to find, then tilt. All in
    /// the first room, in this order; then the player chooses.
    public static let guided = [0, 1, 2, 3, 8, 12]
    /// How many choices are dealt.
    public static let choices = 3

    /// The next level of the guided start, while it isn't over. A player who has already finished a good many
    /// paintings (a save from before N24) is past it, whatever they skipped.
    public var guidedNext: Int? {
        if unlockAll || collected.pictures >= 20 { return nil }
        return Self.guided.first { !isDone($0) }
    }
    public var inGuidedStart: Bool { guidedNext != nil }

    /// The next painting of a room: its first one not yet finished (rooms keep their gentle-to-tricky order).
    public func roomNext(_ w: Int) -> Int? { Game.levels(inWorld: w).first { !isDone($0) } }
    public func roomDone(_ w: Int) -> Bool { roomNext(w) == nil }

    /// Everything finished, and the rooms finished: what the title, Game Center and the widget show.
    public var collected: (pictures: Int, rooms: Int) {
        let pics = (0..<Game.levelCount).filter(isDone).count
        return (pics, (0..<Game.worldCount).filter(roomDone).count)
    }

    /// The favourite room (hearted in the gallery), if any.
    public var favorite: Int? {
        guard let w = JSONValue.parse(save["sandfall-favRoom"])?.int, (0..<Game.worldCount).contains(w) else { return nil }
        return w
    }
    /// Hearts a room (nil: none). One at a time: hearting another moves the heart. If the choice on offer hasn't got
    /// the new favourite in it, it's dealt again so the favourite shows up at once; un-hearting keeps the choice.
    public mutating func setFavorite(_ w: Int?) {
        if let w, (0..<Game.worldCount).contains(w) { setValue("favRoom", String(w)) } else { removeValue("favRoom") }
        if let w, let n = roomNext(w), !storedPicks.isEmpty, !storedPicks.contains(n) { deal(after: level) }
    }

    /// The choice on offer, easiest first: kept from the last deal while all of it is still to do and the rooms
    /// still fit (a new favourite room is in it), else dealt afresh. During the guided start, just its next level.
    public mutating func picks(random: (Int) -> Int = { Int.random(in: 0..<$0) }) -> [Int] {
        if let g = guidedNext { return [g] }
        let kept = storedPicks
        let fav = favorite.flatMap(roomNext)
        if kept.count == min(Self.choices, openRooms.count), kept.allSatisfy({ !isDone($0) }), fav == nil || kept.contains(fav!) {
            return kept
        }
        return deal(after: level, random: random)
    }
    /// What `picks` would show now, without dealing (for views that only look).
    public var shownPicks: [Int] {
        if let g = guidedNext { return [g] }
        return storedPicks.filter { !isDone($0) }
    }

    /// Deals a new choice after level `last` (Dan, 2026-12-25): every room's next painting (not the room just played,
    /// while enough others are left), lined up gentlest to trickiest and cut into thirds; one painting at random from
    /// each third, so the three span the range. The favourite room's next painting takes the place of its third's.
    /// Stored, gentlest first. `random(k)` returns a number in 0..<k.
    @discardableResult
    public mutating func deal(after last: Int?, random: (Int) -> Int = { Int.random(in: 0..<$0) }) -> [Int] {
        let lastRoom = last.flatMap { (0..<Game.levelCount).contains($0) ? Game.place(of: $0).world : nil }
        var rooms = openRooms
        if let lr = lastRoom, rooms.count > Self.choices { rooms.removeAll { $0 == lr } }
        let line = rooms.compactMap(roomNext).sorted { Self.hardness($0) < Self.hardness($1) }
        let fav = favorite.flatMap(roomNext)
        var out: [Int] = []
        if line.count <= Self.choices {
            out = line
            if let f = fav, !out.contains(f) { if out.count == Self.choices { out.removeLast() }; out.append(f) }
        } else {
            let k = Self.choices
            let favThird = fav.flatMap { f in line.firstIndex(of: f).map { $0 * k / line.count } }
            for t in 0..<k {
                if t == favThird, let f = fav { out.append(f); continue }
                let lo = t * line.count / k, hi = (t + 1) * line.count / k
                let pool = line[lo..<hi].filter { $0 != fav }
                if !pool.isEmpty { out.append(pool[pool.startIndex + random(pool.count)]) }
            }
            if let f = fav, !out.contains(f) { out[out.count - 1] = f }   // the favourite was the room just played
        }
        out.sort { Self.hardness($0) < Self.hardness($1) }
        writePicks(out)
        return out
    }

    /// May this level be played now? A finished one (to play again), one on offer, the guided start's next one.
    public func canPlay(_ n: Int) -> Bool {
        guard (0..<Game.levelCount).contains(n) else { return false }
        return unlockAll || isDone(n) || shownPicks.contains(n) || storedPicks.contains(n)
    }

    /// Rooms with something left to do.
    public var openRooms: [Int] { (0..<Game.worldCount).filter { !roomDone($0) } }

    /// For sorting a choice: the level's difficulty first, then the picture (a lower ease means a busier picture).
    static func hardness(_ n: Int) -> Double {
        let d = Game.difficulty.indices.contains(n) ? Double(Game.difficulty[n]) : 0
        let w = Game.place(of: n).world
        let ease = Game.worldEase.indices.contains(w) ? Double(Game.worldEase[w]) : 50
        return d * 100 + (100 - ease) + Double(n) / 1e6
    }

    private var storedPicks: [Int] {
        (JSONValue.parse(save["sandfall-picks"])?.array?.compactMap(\.int) ?? []).filter { (0..<Game.levelCount).contains($0) }
    }
    private mutating func writePicks(_ p: [Int]) {
        setValue("picks", JSONValue.array(p.map { .number(Double($0)) }).text)
    }
}
