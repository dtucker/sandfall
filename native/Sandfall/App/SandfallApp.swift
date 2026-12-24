import SwiftUI
import SandfallKit

@main
struct SandfallApp: App {
    /// Debug launch arguments: `-board <level>` opens that level; with `-autoplay` it plays itself, with `-still` it
    /// draws the start once and stops (no header tips), with `-overlay` it shows frame times. `-fresh` starts as a
    /// new player and keeps nothing (SaveStore). With `-fresh`, `-done 0-13,71` marks those levels finished and
    /// `-order 0,9` sets the worlds found, `-patterns` turns colour patterns on (UI tests and screenshots).
    static let args = ProcessInfo.processInfo.arguments
    static let boardLevel: Int? = {
        guard let n = arg("-board").flatMap(Int.init), (0..<Game.levelCount).contains(n) else { return nil }
        return n
    }()
    static func arg(_ name: String) -> String? {
        guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    @State private var app: AppModel = {
        _ = A11y.shared   // starts following the iPhone's accessibility settings
        SandfallApp.seedDemoProgress()
        return AppModel(level: SandfallApp.boardLevel)
    }()

    var body: some Scene {
        WindowGroup {
            RootView(app: app, autoplay: Self.args.contains("-autoplay"),
                     still: Self.args.contains("-still"), overlay: Self.args.contains("-overlay"))
                // the board's shader is compiled just after the first frame, not before it (launch speed, N17);
                // still well before anyone can open a level
                .task { try? await Task.sleep(for: .milliseconds(150)); SandGPU.shared.warmUp() }
                #if DEBUG
                .overlay(alignment: .topLeading) { StallReport() }
                .onAppear { StallWatch.shared.start() }
                #endif
                // the widget's tap: that picture's world
                .onOpenURL { url in
                    guard let n = WidgetFeed.level(from: url), (0..<Game.levelCount).contains(n) else { return }
                    app.playing = nil
                    app.openGallery(Game.place(of: n).world)
                }
        }
        .commands { LevelCommands(app: app) }
        .onChange(of: phase, initial: true) { _, p in
            guard p == .active else { return }
            // signs in once; then tells Game Center what's done (pictures finished in the web or wrapper app count too)
            GameCenter.shared.signIn()
            let t = SaveStore.shared.progress.collected
            GameCenter.shared.report(pictures: t.pictures, worlds: t.rooms)
        }
    }
    @Environment(\.scenePhase) private var phase

    /// `-done` and `-order` (only with `-fresh`, so a real save is never touched).
    private static func seedDemoProgress() {
        guard args.contains("-fresh") else { return }
        let order = arg("-order")?.split(separator: ",").compactMap { Int($0) } ?? []
        let done = (arg("-done") ?? "").split(separator: ",").flatMap { part -> [Int] in
            let ends = part.split(separator: "-").compactMap { Int($0) }
            guard let a = ends.first else { return [] }
            return Array(a...(ends.last ?? a))
        }
        let patterns = args.contains("-patterns")
        guard !order.isEmpty || !done.isEmpty || patterns else { return }
        SaveStore.shared.update { p in
            if patterns { p.setFlag("cb", true) }
            for w in order { p.choose(world: w) }
            for n in done { p.recordWin(n, stars: 2) }
            if let last = done.last { p.setLevel(last) }
        }
    }
}
