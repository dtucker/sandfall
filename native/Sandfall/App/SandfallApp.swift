import SwiftUI
import SandfallKit

@main
struct SandfallApp: App {
    /// Debug launch arguments: `-board <level>` opens that level; with `-autoplay` it plays itself, with `-still` it
    /// draws the start once and stops (no header tips), with `-overlay` it shows frame times. `-fresh` starts as a
    /// new player and keeps nothing (SaveStore).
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
                    .onAppear { SaveStore.shared.update { $0.setLevel(n) } }
            }
        }
        .onChange(of: phase, initial: true) { _, p in
            guard p == .active else { return }
            // signs in once; then tells Game Center what's done (pictures finished in the web or wrapper app count too)
            GameCenter.shared.signIn()
            let t = SaveStore.shared.progress.totals
            GameCenter.shared.report(pictures: t.pictures, worlds: t.worlds)
        }
    }
    @Environment(\.scenePhase) private var phase

    /// The level played last (the web's `sandfall-level`), else the first.
    static var lastLevel: Int { SaveStore.shared.progress.level }
}
