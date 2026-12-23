import Foundation

/// Where each world's levels start, from the exported engine.json in the repo (worlds can be any size since
/// 2026-12-14). The UI tests don't link the engine, so they read the file themselves.
enum WorldSizes {
    static let sizes: [Int] = {
        struct E: Decodable { let sizes: [Int]? }
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sandfall/Resources/Levels/engine.json")
        return (try? JSONDecoder().decode(E.self, from: Data(contentsOf: url)))?.sizes ?? Array(repeating: 71, count: 42)
    }()
    static func start(of w: Int) -> Int { sizes.prefix(w).reduce(0, +) }
}
