import Foundation

/// A golden fixture: actions a bot took in the web version and the state hashes the JS engine reached replaying
/// them with fixed dice. The Swift engine must reach the same hashes (docs/DATA.md, "Golden fixtures").
public struct GoldenLevel: Decodable, Sendable {
    public enum Action: Decodable, Sendable, Equatable {
        /// Belt: send the front jar of this line, before tick `t`.
        case place(t: Int, line: Int)
        /// Tray: these start pieces now sit at (r, c), before tick `t`; the sand starts flowing.
        case set(t: Int, moves: [Move])
        public var t: Int { switch self { case .place(let t, _), .set(let t, _): t } }

        enum CodingKeys: String, CodingKey { case t, place, set }
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let t = try c.decode(Int.self, forKey: .t)
            if let q = try c.decodeIfPresent(Int.self, forKey: .place) { self = .place(t: t, line: q) }
            else { self = .set(t: t, moves: try c.decode([Move].self, forKey: .set)) }
        }
    }
    public struct Move: Decodable, Sendable, Equatable {
        public let piece: Int, r: Double, c: Double
        public init(from decoder: Decoder) throws {
            var u = try decoder.unkeyedContainer()
            piece = try u.decode(Int.self); r = try u.decode(Double.self); c = try u.decode(Double.self)
        }
    }
    public struct Check: Decodable, Sendable {
        public let t: Int, grid: String, jars: String, remaining: Int
        public init(from decoder: Decoder) throws {
            var u = try decoder.unkeyedContainer()
            t = try u.decode(Int.self); grid = try u.decode(String.self); jars = try u.decode(String.self); remaining = try u.decode(Int.self)
        }
    }
    public let n: Int, mode: Mode, seed: UInt32
    public let actions: [Action]
    public let botWon: Bool, won: Bool, end: Int
    public let hashes: [Check]
}

public struct GoldenWorld: Decodable, Sendable { public let version: Int, levels: [GoldenLevel] }

public enum Golden {
    public static func world(_ w: Int, at dir: URL) throws -> GoldenWorld {
        try JSONDecoder().decode(GoldenWorld.self, from: Data(contentsOf: dir.appendingPathComponent(String(format: "world-%02d.json", w + 1))))
    }
}
