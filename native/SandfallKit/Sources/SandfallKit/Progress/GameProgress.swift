import Foundation

/// A save as the web game keeps it in localStorage, and as the wrapper app mirrors it to iCloud: every key starts
/// with `sandfall-`, every value is a string (JSON for most keys). The native app keeps the same format, so a save
/// moves between the web game, the wrapper app and the native app untouched. Keys: docs/GAME.md, "Saves".
public typealias Save = [String: String]

/// The player's progress: finished levels, the worlds found and in what order, the world offer, the last level.
/// A port of the web game's `loadSaves`, `migrate15`, `migrate71`, `levelOpen`, `nextLevelAfter`, `picksOwed`,
/// `currentOffer`, `chooseWorld` and `progressTotals` (lab/sandfall.html). Checked against the web on the samples in
/// Tests/SandfallKitTests/Saves (made by tools/export/saves.js).
///
/// Every change is written back into `save` as the web would write it; keys this model doesn't use (gems, owned
/// glass, my pictures and other legacy keys) are kept untouched.
public struct GameProgress: Sendable {
    public private(set) var save: Save
    /// Stars per finished level, keyed `L<n>` (plus `lab<i>` and `c-<key>` from the web's lab and custom levels).
    public private(set) var stars: [String: Int]
    /// Worlds in the order this player found them. Always starts with 0 (Bauhaus).
    public private(set) var order: [Int]
    /// Worlds offered to pick from (rebuilt by `currentOffer` when it runs short).
    public private(set) var offer: [Int]
    /// The web's testing switch: every level open.
    public let unlockAll: Bool
    /// The level the game opens on (the web's boot check: missing or out of range → 0).
    public private(set) var level: Int

    static var worlds: Int { Game.worldCount }
    static var levels: Int { Game.levelCount }

    /// Loads a save, running the web's migrations, which write their results into the save (as the web does).
    public init(_ save: Save) {
        self.save = save
        stars = Self.starsDict(save["sandfall-stars"]) ?? [:]
        unlockAll = JSONValue.parse(save["sandfall-unlockAll"]) == .bool(true)
        order = []
        offer = []
        level = 0
        var gates = JSONValue.parse(save["sandfall-gates"])?.array?.compactMap(\.int) ?? []
        if let o = JSONValue.parse(save["sandfall-order"])?.array?.compactMap(\.int), !o.isEmpty {
            order = o
        } else {
            // first run of this version: world 1, then every world this player already has pictures done in
            order = [0]
            for w in 1..<Self.worlds where Game.levels(inWorld: w).contains(where: { (stars["L\($0)"] ?? 0) != 0 }) {
                order.append(w)
            }
            let lastN = Self.parseInt(save["sandfall-level"]) ?? 0
            let lw = (0..<Self.levels).contains(lastN) ? Game.place(of: lastN).world : -1
            if lw > 0 && lw < Self.worlds && !order.contains(lw) { order.append(lw) }
            write("order", order)
        }
        // the Bauhaus world is always the first one
        if order[0] != 0 { order = [0] + order.filter { $0 != 0 }; write("order", order) }
        offer = (JSONValue.parse(save["sandfall-offer"])?.array?.compactMap(\.int) ?? []).filter { !order.contains($0) }
        var keptOpen = JSONValue.parse(save["sandfall-keptOpen"])?.int ?? 0
        if layout < 2 { migrate(from15: true, gates: &gates, keptOpen: &keptOpen) }
        if layout < 3 { migrate(from15: false, gates: &gates, keptOpen: &keptOpen) }
        let saved = Self.parseInt(self.save["sandfall-level"]) ?? 0
        level = (0..<Self.levels).contains(saved) ? saved : 0
    }

    /// Which set of levels the save's progress belongs to. Bump it when the levels themselves are replaced (the
    /// museum-art worlds, Dan 2026-12-14: "start it all over"); a save from another set keeps its settings and loses
    /// its progress. A save without the key is from set 1.
    public static let contentVersion = 3   // 3: one level per artwork, sized worlds, Post-Impressionism first (2026-12-19)
    static let progressKeys = ["sandfall-stars", "sandfall-order", "sandfall-offer", "sandfall-gates", "sandfall-keptOpen",
                               "sandfall-level", "sandfall-gemsGot", "sandfall-layout", "sandfall-unlockAll",
                               "sandfall-picks", "sandfall-favRoom", "sandfall-pickViews"]
    public static func forCurrentContent(_ save: Save) -> Save {
        let v = Int(save["sandfall-content"] ?? "1") ?? 1
        if v == contentVersion { return save }
        var s = save
        for k in progressKeys { s[k] = nil }
        s["sandfall-content"] = String(contentVersion)
        s["sandfall-layout"] = "3"
        return s
    }

    /// Save-format version: 1 = 15-level worlds, 2 = 30, 3 = 71 (today).
    var layout: Double { JSONValue.parse(save["sandfall-layout"]).map { $0.number ?? 0 } ?? 1 }

    // MARK: - migrations

    /// `migrate15` (worlds were 15 levels; their spots move into 30-level worlds) and `migrate71` (30 → 71).
    private mutating func migrate(from15: Bool, gates: inout [Int], keptOpen: inout Int) {
        let (from, to) = from15 ? (15, 30) : (30, 71)   // the old layouts (worlds of 15, 30, then 71)
        let mv = { (n: Int) in n / from * to + n % from }
        let remap = { (o: [String: Int]) -> [String: Int] in
            var r: [String: Int] = [:]
            for (k, v) in o { if let n = Self.levelKey(k) { r["L\(mv(n))"] = v } else { r[k] = v } }
            return r
        }
        let had = Self.starsDict(save["sandfall-stars"])
        if let had { stars = remap(had); writeStars() }
        let tot = stars.filter { Self.levelKey($0.key) != nil }.values.reduce(0, +)
        if from15 {
            if had != nil {
                keptOpen = [0, 20, 45, 75, 110, 150].filter { tot >= $0 }.count
                write("keptOpen", keptOpen)
            }
        } else {
            if let gg = Self.starsDict(save["sandfall-gemsGot"]) { save["sandfall-gemsGot"] = Self.text(remap(gg)) }
            keptOpen = max(keptOpen, [0, 40, 90, 150, 215, 285, 360, 440, 520, 600, 680, 760].filter { tot >= $0 }.count)
            write("keptOpen", keptOpen)
        }
        gates = gates.map(mv)
        write("gates", gates)
        if save["sandfall-level"] != nil { save["sandfall-level"] = String(mv(Self.parseInt(save["sandfall-level"]) ?? 0)) }
        write("layout", from15 ? 2 : 3)
    }

    // MARK: - the road through a world

    /// Each world's road: `parents[i]` is the spot whose finish opens spot i (-1 for the first), `side` the spur
    /// spots (`ROUTES`). Two 15-spot halves alternate from world to world, twice, then a closing stretch.
    public struct Route: Sendable, Equatable { public let parents: [Int], side: [Int] }
    /// The 71-spot road for even and odd worlds; a world of n levels uses its first n spots (every parent comes before
    /// its child), as the web does since worlds can be any size.
    static let fullRoutes: [Route] = {
        let halves: [(parents: [Int], side: [Int])] = [
            ([-1, 0, 1, 2, 2, 4, 5, 6, 7, 6, 9, 10, 11, 11, 13], [3, 7, 8, 12]),
            ([-1, 0, 1, 2, 1, 4, 5, 6, 7, 7, 9, 10, 11, 10, 13], [2, 3, 8, 11, 12]),
        ]
        let tail: (parents: [Int], side: [Int]) = ([-1, 0, 1, 1, 3, 4, 5, 5, 7, 8, 9], [2, 6, 7])
        return (0..<2).map { w in
            let a = halves[w % 2], b = halves[(w + 1) % 2]
            var parents: [Int] = [], side: [Int] = []
            for h in [a, b, a, b, tail] {
                let off = parents.count
                parents += h.parents.map { $0 < 0 ? off - 1 : $0 + off }
                side += h.side.map { $0 + off }
            }
            return Route(parents: parents, side: side)
        }
    }()

    public static func route(_ w: Int) -> Route {
        let r = fullRoutes[w % 2], n = Game.size(of: w)
        return Route(parents: Array(r.parents.prefix(n)), side: r.side.filter { $0 < n })
    }
    public static var routes: [Route] { (0..<Game.worldCount).map(route) }
    /// A world's last picture: its last spot on the main road (a small world's road can end beside a spur).
    public static func last(ofWorld w: Int) -> Int {
        let side = fullRoutes[w % 2].side
        var i = Game.size(of: w) - 1
        while i > 0 && side.contains(i) { i -= 1 }
        return Game.start(of: w) + i
    }

    /// The level whose finish opens level n, or -1.
    public static func parent(of n: Int) -> Int {
        let (w, i) = Game.place(of: n)
        let p = fullRoutes[w % 2].parents[i]
        return p < 0 ? -1 : Game.start(of: w) + p
    }
    public static func isSide(_ n: Int) -> Bool { let (w, i) = Game.place(of: n); return fullRoutes[w % 2].side.contains(i) }

    // MARK: - questions

    public func stars(of n: Int) -> Int { stars["L\(n)"] ?? 0 }
    public func isDone(_ n: Int) -> Bool { stars(of: n) > 0 }
    public func isWorldOpen(_ w: Int) -> Bool { unlockAll || order.contains(w) }
    public func isOpen(_ n: Int) -> Bool {
        guard (0..<Self.levels).contains(n) else { return false }
        if unlockAll { return true }
        let p = Self.parent(of: n)
        return isWorldOpen(Game.place(of: n).world) && (p < 0 || isDone(p))
    }
    /// A world is finished when its last picture is.
    public func isWorldDone(_ w: Int) -> Bool { isDone(Self.last(ofWorld: w)) }
    public var lockedWorlds: [Int] { (0..<Self.worlds).filter { !order.contains($0) } }
    /// Worlds the player has earned the right to pick and hasn't yet.
    public var picksOwed: Int {
        if lockedWorlds.isEmpty { return 0 }
        return max(0, order.filter(isWorldDone).count - (order.count - 1))
    }
    public func doneCount(inWorld w: Int) -> Int { Game.levels(inWorld: w).filter(isDone).count }
    /// Pictures finished and worlds finished, counting found worlds only (what Game Center is told).
    public var totals: (pictures: Int, worlds: Int) {
        (order.map(doneCount(inWorld:)).reduce(0, +), order.filter(isWorldDone).count)
    }

    /// Where "Next level" goes after level n: the next picture in number order that is open and not finished yet,
    /// else the first one still to play earlier in the world; -1 when the world has nothing left to play (time to
    /// pick the next world). The native app's rule (Dan, Dec 2026: the gallery is a plain grid, so following the
    /// road's main line and skipping side spots looked like pictures being skipped). The web's rule, main road
    /// before side spots, is `webNext(after:)`.
    public func next(after n: Int) -> Int {
        guard (0..<Self.levels).contains(n) else { return -1 }
        let all = Array(Game.levels(inWorld: Game.place(of: n).world))
        let todo = { (g: Int) in isOpen(g) && !isDone(g) && g != n }
        if let k = all.first(where: { $0 > n && todo($0) }) { return k }
        return all.first(where: todo) ?? -1
    }

    /// The web's `nextLevelAfter`: the next stop along the road if it's still to play, then the first unplayed open
    /// level after this one (main road before side spots), then anything unplayed earlier in the world.
    public func webNext(after n: Int) -> Int {
        guard (0..<Self.levels).contains(n) else { return -1 }
        let all = Array(Game.levels(inWorld: Game.place(of: n).world))
        let todo = { (g: Int) in isOpen(g) && !isDone(g) && g != n }
        let mainFirst = { (a: Int, b: Int) -> Bool in
            let sa = Self.isSide(a), sb = Self.isSide(b)
            return sa != sb ? !sa : a < b
        }
        if let k = all.filter({ Self.parent(of: $0) == n && todo($0) }).sorted(by: mainFirst).first { return k }
        if let k = all.filter({ $0 > n && todo($0) }).sorted(by: mainFirst).first { return k }
        return all.first(where: todo) ?? -1
    }

    // MARK: - changes

    /// Records a finished level, keeping the best stars. Returns true if this beat the old best.
    @discardableResult
    public mutating func recordWin(_ n: Int, stars s: Int) -> Bool {
        let s = max(1, s)
        guard (0..<Self.levels).contains(n), s > stars(of: n) else { return false }
        stars["L\(n)"] = s
        writeStars()
        return true
    }

    /// The level being played (the web's `sandfall-level`, a bare number).
    public mutating func setLevel(_ n: Int) {
        guard (0..<Self.levels).contains(n) else { return }
        level = n
        save["sandfall-level"] = String(n)
    }

    /// The worlds to pick from, when a pick is owed: the stored offer if at least two of it (or all that are left)
    /// are still locked, else 2-3 new random locked worlds, stored. `random(k)` returns a number in 0..<k.
    public mutating func currentOffer(random: (Int) -> Int = { Int.random(in: 0..<$0) }) -> [Int] {
        guard picksOwed > 0 else { return [] }
        let locked = lockedWorlds
        offer = offer.filter(locked.contains)
        if offer.count < min(locked.count, 2) {
            var pool = Self.offerPool(locked, picked: order.count)
            offer = []
            for _ in 0..<min(3, pool.count) { offer.append(pool.remove(at: random(pool.count))) }
            write("offer", offer)
        }
        return offer
    }

    /// Posters early (Dan, 2026-12-22): while the player has picked at most two worlds after the first (the order
    /// holds three or fewer), the offer comes from the poster worlds still locked, if three or more are; as the web's
    /// `offerPool`.
    static func offerPool(_ locked: [Int], picked: Int) -> [Int] {
        let posters = Game.posterWorlds
        let p = locked.filter { posters.indices.contains($0) && posters[$0] }
        return picked <= 3 && p.count >= 3 ? easierHalf(p) : easierHalf(locked)
    }

    /// Offers lean easy (Dan, 2026-12-18): the three are drawn from the easier half of the locked worlds (at least
    /// three), by `Game.worldEase`, as the web's `easierHalf`.
    static func easierHalf(_ locked: [Int]) -> [Int] {
        let ease = Game.worldEase
        let by = locked.sorted { a, b in
            let ea = ease.indices.contains(a) ? ease[a] : 0, eb = ease.indices.contains(b) ? ease[b] : 0
            return ea != eb ? ea > eb : a < b
        }
        return Array(by.prefix(max(3, (by.count + 1) / 2)))
    }

    /// The player picks the next world.
    public mutating func choose(world w: Int) {
        guard (0..<Self.worlds).contains(w), !order.contains(w) else { return }
        order.append(w)
        offer = []
        write("order", order)
        write("offer", offer)
    }

    // MARK: - small keys: tutorials seen and switches

    /// Tutorials already shown (`sandfall-seen`, plus the older `-seen-slide` and `-seen-blocks`).
    public func hasSeen(_ key: String) -> Bool {
        if JSONValue.parse(save["sandfall-seen"])?.object?[key]?.truthy == true { return true }
        return save["sandfall-seen-\(key)"] == "1"
    }
    public mutating func markSeen(_ key: String) {
        var seen = JSONValue.parse(save["sandfall-seen"])?.object ?? [:]
        seen[key] = .bool(true)
        save["sandfall-seen"] = JSONValue.object(seen).text
    }
    /// Shows a tutorial again (Settings, "Show tips again").
    public mutating func forget(_ key: String) {
        var seen = JSONValue.parse(save["sandfall-seen"])?.object ?? [:]
        if seen.removeValue(forKey: key) != nil { save["sandfall-seen"] = JSONValue.object(seen).text }
        save["sandfall-seen-\(key)"] = nil
    }
    /// A switch stored as "1"/"0" under `sandfall-<name>`; missing means `default`.
    public func flag(_ name: String, default d: Bool) -> Bool {
        guard let v = save["sandfall-\(name)"] else { return d }
        return v != "0"
    }
    public mutating func setFlag(_ name: String, _ on: Bool) { save["sandfall-\(name)"] = on ? "1" : "0" }
    /// A plain string setting under `sandfall-<name>` (the app's own keys, such as `hapticLevel`).
    public mutating func setValue(_ name: String, _ value: String) { save["sandfall-\(name)"] = value }
    /// Removes a plain setting (`sandfall-<name>`).
    public mutating func removeValue(_ name: String) { save["sandfall-\(name)"] = nil }
    /// Stamps the save with the time of this change (ms since 1970, as the wrapper's `sandfall-savedAt`).
    public mutating func stamp(_ date: Date = Date()) {
        save["sandfall-savedAt"] = String(Int64(date.timeIntervalSince1970 * 1000))
    }

    // MARK: - merging two copies (this device and iCloud)

    /// When the phone's copy and iCloud's disagree, the newer one (`sandfall-savedAt`) is the base, as in the wrapper
    /// app, but nothing finished is lost: stars keep the best of both, worlds found on either copy stay found (the
    /// base's order first), and tutorials seen on either stay seen. Both copies are migrated first.
    /// Erase progress (Settings): every progress key goes, settings and seen tips stay, and the time is kept in
    /// `sandfall-erasedAt` so `merge` ignores the progress of any copy saved before it (another device, iCloud).
    public static func erased(_ save: Save, at date: Date = Date()) -> Save {
        var s = save
        for k in progressKeys { s[k] = nil }
        s["sandfall-content"] = String(contentVersion)
        s["sandfall-layout"] = "3"
        let ms = String(Int64(date.timeIntervalSince1970 * 1000))
        s["sandfall-erasedAt"] = ms
        s["sandfall-savedAt"] = ms
        return s
    }

    public static func merge(_ a: Save, _ b: Save) -> Save {
        let stampOf = { (s: Save) in Double(s["sandfall-savedAt"] ?? "") ?? 0 }
        let erasedOf = { (s: Save) in Double(s["sandfall-erasedAt"] ?? "") ?? 0 }
        let erasedAt = max(erasedOf(a), erasedOf(b))
        if erasedAt > 0 {
            // a copy saved before the last erase keeps its settings but brings no progress back
            let clean = { (s: Save) -> Save in
                guard stampOf(s) <= erasedAt else { return s }
                var t = s
                for k in progressKeys { t[k] = nil }
                return t
            }
            var r = mergeKept(clean(a), clean(b))
            r["sandfall-erasedAt"] = String(Int64(erasedAt))
            return r
        }
        return mergeKept(a, b)
    }

    private static func mergeKept(_ a: Save, _ b: Save) -> Save {
        let stampOf = { (s: Save) in Double(s["sandfall-savedAt"] ?? "") ?? 0 }
        let (newer, older) = stampOf(b) > stampOf(a) ? (GameProgress(b), GameProgress(a)) : (GameProgress(a), GameProgress(b))
        var m = newer
        var better = false
        for (k, v) in older.stars where v > (m.stars[k] ?? 0) { m.stars[k] = v; better = true }
        if better { m.writeStars() }
        let more = older.order.filter { !m.order.contains($0) }
        if !more.isEmpty {
            m.order += more
            m.offer = m.offer.filter { !m.order.contains($0) }
            m.write("order", m.order)
        }
        for (k, v) in JSONValue.parse(older.save["sandfall-seen"])?.object ?? [:] where v.truthy && !m.hasSeen(k) { m.markSeen(k) }
        for k in ["slide", "blocks"] where older.save["sandfall-seen-\(k)"] == "1" { m.save["sandfall-seen-\(k)"] = "1" }
        return m.save
    }

    // MARK: - JSON as the web writes it

    private mutating func write(_ key: String, _ value: Int) { save["sandfall-\(key)"] = String(value) }
    private mutating func write(_ key: String, _ value: [Int]) {
        save["sandfall-\(key)"] = JSONValue.array(value.map { .number(Double($0)) }).text
    }
    private mutating func writeStars() { save["sandfall-stars"] = Self.text(stars) }
    static func text(_ d: [String: Int]) -> String { JSONValue.object(d.mapValues { .number(Double($0)) }).text }

    static func starsDict(_ s: String?) -> [String: Int]? {
        guard let o = JSONValue.parse(s)?.object else { return nil }
        return o.mapValues { $0.int ?? 0 }
    }
    static func levelKey(_ k: String) -> Int? {
        guard k.hasPrefix("L"), k.count > 1, k.dropFirst().allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(k.dropFirst())
    }
    /// `parseInt(s, 10)`: optional leading spaces and sign, then digits; nil (NaN) if there are none.
    static func parseInt(_ s: String?) -> Int? {
        guard let s else { return nil }
        var t = Substring(s).drop(while: { $0 == " " || $0 == "\t" || $0 == "\n" })
        var neg = false
        if let f = t.first, f == "-" || f == "+" { neg = f == "-"; t = t.dropFirst() }
        let digits = t.prefix(while: { $0.isASCII && $0.isNumber })
        guard !digits.isEmpty, let n = Int(digits.prefix(15)) else { return nil }
        return neg ? -n : n
    }
}
