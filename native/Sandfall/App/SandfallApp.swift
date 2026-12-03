import SwiftUI
import SandfallKit

@main
struct SandfallApp: App {
    /// Debug launch arguments: `-board <level>` opens that level; with `-autoplay` it plays itself, with `-still` it
    /// draws the start once and stops (no header tips), with `-overlay` it shows frame times.
    static let args = ProcessInfo.processInfo.arguments
    static let boardLevel: Int? = {
        guard let i = args.firstIndex(of: "-board"), i + 1 < args.count, let n = Int(args[i + 1]),
              (0..<Game.levelCount).contains(n) else { return nil }
        return n
    }()
    @State private var app = AppModel(screen: boardLevel.map { .level($0) } ?? .home)

    var body: some Scene {
        WindowGroup {
            switch app.screen {
            case .home:
                HomeView(play: { app.screen = .level(Self.lastLevel) })
            case .level(let n):
                LevelScreen(n: n, app: app, autoplay: Self.args.contains("-autoplay"),
                            still: Self.args.contains("-still"), overlay: Self.args.contains("-overlay"))
                    .id("\(n)-\(app.generation)")
                    .onAppear { UserDefaults.standard.set(String(n), forKey: "sandfall-level") }
            }
        }
    }

    /// The level played last (the web's `sandfall-level`), else the first.
    static var lastLevel: Int { Int(UserDefaults.standard.string(forKey: "sandfall-level") ?? "") ?? 0 }
}
