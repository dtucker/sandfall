import Foundation

// The level data exported from the web version by tools/export/levels.js. Schemas: docs/DATA.md.

/// `Levels/engine.json`: the engine's fixed numbers, as the web version has them.
public struct EngineConstants: Codable, Sendable {
    public struct JarType: Codable, Sendable {
        public let bw: Double, bh: Double, cw: Int, ch: Int, weight: Double, mouth: Double, vol: Double
        public let necks: [Double]?
    }
    public struct PerFloor: Codable, Sendable { public let belt: [Int], tray: [Int] }
    public let version: Int
    public let GW: Int, GH: Int, GC: Int, G: Int, AW: Int
    public let STEP: Double, SC: Double, RATE: Int, GRAV: Double
    public let JC: Double, SPEED: Double, ENTRY: Double, LOOP: Double, GAP: Double
    public let REACH_UP: Int, SLIP: Double, SAND_STEPS: Int, TOUCH: Double, EPS: Double
    /// A tray jar's drawing width in grain columns (its openings are a share of this).
    public let trayJarW: Double
    /// Tray jar openings per type, in grain columns: [offset from the jar's centre, half width] (`jarSpans`).
    public let trayOpenings: [String: [[Double]]]
    /// Tilt pots slow by this factor every step (`Math.pow(0.12, STEP)` as the web computes it).
    public let tiltDrag: Double
    public let perWorld: Int, levelCount: Int
    public let types: [String: JarType]
    /// How many cells the floor is raised in each column (`floorFor`), for belt levels and for tray levels.
    public let floor: PerFloor
    /// Which way sand on the floor creeps in each column (-1, 0, +1) (`flowFor`).
    public let flow: PerFloor
    public let worlds: [String]
}

public enum Mode: String, Codable, Sendable { case belt, slide, blocks, pour, tilt }

public struct Jar: Codable, Sendable, Equatable {
    /// Colour index into the level picture's palette.
    public let c: Int
    /// Grains it holds when full.
    public let cap: Int
    /// jar, vial, flask, jug, bottle; or shape for a blocks-level pot.
    public let type: String
}

public struct Belt: Codable, Sendable {
    /// How many jars can ride or wait to board at once.
    public let slots: Int
    /// The lines of waiting jars, front first.
    public let lines: [[Jar]]
}

public struct TrayPiece: Codable, Sendable {
    public let r: Double, c: Double
    /// The cells it covers, as [row, column] offsets from (r, c).
    public let cells: [[Int]]
    public let jar: Jar?
    public let block: Bool?
}

public struct Tray: Codable, Sendable {
    public let rows: Int, cols: Int
    public let pieces: [TrayPiece]
}

public struct Bonus: Codable, Sendable {
    /// Pour: the layered scene (bands, dunes, peaks) and its colours, lightest first.
    public let scene: String?
    public let colors: [String]?
    /// Tilt: the par time.
    public let par: Int?
}

public struct Level: Codable, Sendable {
    public let n: Int, index: Int, name: String, mode: Mode, difficulty: Int
    /// FNV-1a of the starting sand (see `StartGrid.hash`).
    public let startHash: String
    /// Sand grains at the start.
    public let grains: Int
    public let belt: Belt?
    public let tray: Tray?
    /// Moves for three stars, and for two.
    public let par: [Int]?
    public let bonus: Bonus?

    /// Every jar or pot, in the order the golden fixtures number them (belt lines in order; tray pieces in order).
    public var jars: [Jar] {
        if let belt { return belt.lines.flatMap { $0 } }
        return tray?.pieces.compactMap(\.jar) ?? []
    }
}

/// `Levels/world-NN.json`.
public struct WorldLevels: Codable, Sendable {
    public let version: Int, index: Int, name: String, color: String
    public let levels: [Level]
}

public enum LevelData {
    public static func engine(at dir: URL) throws -> EngineConstants {
        try JSONDecoder().decode(EngineConstants.self, from: Data(contentsOf: dir.appendingPathComponent("engine.json")))
    }
    public static func world(_ w: Int, at dir: URL) throws -> WorldLevels {
        let url = dir.appendingPathComponent(String(format: "world-%02d.json", w + 1))
        return try JSONDecoder().decode(WorldLevels.self, from: Data(contentsOf: url))
    }
}
