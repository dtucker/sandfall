import Foundation

/// Facts about the game that every layer shares. The engine, level data and progress arrive in N2-N5 and N10.
public enum Game {
    /// Every level picture is a square of this many cells per side (one grain per cell).
    public static let pictureSize = 192
    /// How many levels each world has (Dan, 2026-12-14: any size, 12 to 70 pictures; 71 each before), as the web's
    /// `SIZES`. Read from the bundle's `Levels/engine.json` (`sizes`) the first time it's needed; `configure(sizes:)`
    /// sets it directly (tests). A world's levels are numbered `start(of: w) ..< start(of: w) + size(of: w)`.
    nonisolated(unsafe) private static var _sizes: [Int]?
    nonisolated(unsafe) private static var _starts: [Int] = []
    public static var sizes: [Int] {
        if let s = _sizes { return s }
        configure(sizes: bundledSizes() ?? Array(repeating: 71, count: 42))
        return _sizes!
    }
    public static func configure(sizes: [Int]) {
        _sizes = sizes
        var starts: [Int] = [], a = 0
        for n in sizes { starts.append(a); a += n }
        _starts = starts
    }
    /// Each world's median picture ease, 0-100 (bold, clear colours are easier; Dan 2026-12-18), from engine.json
    /// (`ease`). World offers lean toward the easier worlds. `configure(ease:)` sets it directly (tests).
    nonisolated(unsafe) private static var _ease: [Int]?
    public static var worldEase: [Int] {
        if let e = _ease, e.count == worldCount { return e }
        let e = bundledEngine()?.ease ?? []
        _ease = e.count == worldCount ? e : Array(repeating: 50, count: worldCount)
        return _ease!
    }
    public static func configure(ease: [Int]) { _ease = ease }
    /// Which worlds are poster worlds (WPA, Belle Époque, Art Nouveau, circus, magic), from engine.json (`posters`).
    /// The first picks are offered from these (Dan, 2026-12-22). `configure(posters:)` sets it directly (tests).
    nonisolated(unsafe) private static var _posters: [Bool]?
    public static var posterWorlds: [Bool] {
        if let p = _posters, p.count == worldCount { return p }
        let p = bundledEngine()?.posters ?? []
        _posters = p.count == worldCount ? p : Array(repeating: false, count: worldCount)
        return _posters!
    }
    public static func configure(posters: [Bool]) { _posters = posters }
    /// Each level's difficulty (the web's `difficultyFor`), from engine.json (`difficulty`): sorts a choice (N24).
    nonisolated(unsafe) private static var _difficulty: [Int]?
    public static var difficulty: [Int] {
        if let d = _difficulty, d.count == levelCount { return d }
        let d = bundledEngine()?.difficulty ?? []
        _difficulty = d.count == levelCount ? d : Array(repeating: 0, count: levelCount)
        return _difficulty!
    }
    private static func bundledSizes() -> [Int]? { bundledEngine()?.sizes }
    private struct EngineFacts: Decodable { let sizes: [Int]?; let ease: [Int]?; let posters: [Bool]?; let difficulty: [Int]? }
    private static func bundledEngine() -> EngineFacts? {
        typealias E = EngineFacts
        // the app's bundle; else (the engine's tests on Linux) the exported file in the repo
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sandfall/Resources/Levels/engine.json")
        guard let url = Bundle.main.url(forResource: "engine", withExtension: "json", subdirectory: "Levels") ?? repo as URL?,
              let d = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(E.self, from: d)
    }
    /// Number of worlds.
    public static var worldCount: Int { sizes.count }
    /// All levels, including the bonus tilt levels.
    public static var levelCount: Int { sizes.reduce(0, +) }
    /// The biggest world (the road through a world is cut from a 71-spot road, so never more than 71).
    public static var maxWorldSize: Int { sizes.max() ?? 0 }
    public static func size(of world: Int) -> Int { sizes[world] }
    public static func start(of world: Int) -> Int { _ = sizes; return _starts[world] }
    /// The global level numbers of a world.
    public static func levels(inWorld w: Int) -> Range<Int> { start(of: w) ..< start(of: w) + size(of: w) }

    /// The world (0-based) and the level within it (0-based) for a global level number.
    public static func place(of level: Int) -> (world: Int, index: Int) {
        precondition((0..<levelCount).contains(level), "level \(level) out of range")
        _ = sizes
        var lo = 0, hi = _starts.count - 1
        while lo < hi { let m = (lo + hi + 1) / 2; if _starts[m] <= level { lo = m } else { hi = m - 1 } }
        return (lo, level - _starts[lo])
    }
}
