/// Facts about the game that every layer shares. The engine, level data and progress arrive in N2-N5 and N10.
public enum Game {
    /// Every level picture is a square of this many cells per side (one grain per cell).
    public static let pictureSize = 192
    /// Levels per world, as in the web version (`PER_WORLD`).
    public static let levelsPerWorld = 71
    /// Number of worlds.
    public static let worldCount = 36
    /// All levels, including the bonus pour and tilt levels.
    public static var levelCount: Int { levelsPerWorld * worldCount }

    /// The world (0-based) and the level within it (0-based) for a global level number.
    public static func place(of level: Int) -> (world: Int, index: Int) {
        precondition((0..<levelCount).contains(level), "level \(level) out of range")
        return (level / levelsPerWorld, level % levelsPerWorld)
    }
}
