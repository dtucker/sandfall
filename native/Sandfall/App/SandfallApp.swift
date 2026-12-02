import SwiftUI
import SandfallKit

@main
struct SandfallApp: App {
    /// Debug launch arguments: `-board <level>` opens that level's board; with `-autoplay` it plays itself, with
    /// `-still` it draws the start once and stops, with `-overlay` it shows frame times.
    static let args = ProcessInfo.processInfo.arguments
    static let boardLevel: Int? = {
        guard let i = args.firstIndex(of: "-board"), i + 1 < args.count, let n = Int(args[i + 1]),
              (0..<Game.levelCount).contains(n) else { return nil }
        return n
    }()

    @MainActor static func isBonus(_ n: Int) -> Bool { [Mode.pour, Mode.tilt].contains(GameData.shared.level(n).mode) }

    var body: some Scene {
        WindowGroup {
            if let n = Self.boardLevel, Self.isBonus(n) {
                BonusPreviewScreen(level: n, autoplay: Self.args.contains("-autoplay"),
                                   still: Self.args.contains("-still"), overlay: Self.args.contains("-overlay"))
            } else if let n = Self.boardLevel {
                BoardPreviewScreen(level: n, autoplay: Self.args.contains("-autoplay"),
                                   still: Self.args.contains("-still"), overlay: Self.args.contains("-overlay"))
            } else {
                HomeView()
            }
        }
    }
}
