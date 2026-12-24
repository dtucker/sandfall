import SandfallKit
import SwiftUI

/// Where the player is. The title is the root of a navigation stack (the gallery of rooms → a room's wall); a level
/// is presented over it, full screen, zooming out of its frame (`playing`), and so is the choice of what to play next
/// (`choosing`, N24).
@MainActor @Observable
final class AppModel {
    enum Route: Hashable { case worlds, gallery(Int), choose }
    var path: [Route] = []
    /// The level being played, if any (the full-screen cover).
    var playing: Int?
    /// The choice of the next painting is up (in the same cover), after this level (nil: from a menu). N24.
    var choosing: Int??
    var coverUp: Bool { playing != nil || choosing != nil }
    /// The level last played: where the cover zooms back to after it closes, and where the gallery scrolls.
    private(set) var lastPlayed: Int
    /// Set when Next level moves to another picture while a level is open: the gallery scrolls to it behind the cover.
    var scrollTarget: Int?
    /// Bumped by Restart, so the level view (and its game) is rebuilt from scratch.
    private(set) var generation = 0

    init(level: Int?) {
        lastPlayed = level ?? SaveStore.shared.progress.level
        if let n = level {
            path = [.worlds, .gallery(Game.place(of: n).world)]
            playing = n
        }
    }

    var progress: GameProgress { SaveStore.shared.progress }
    /// The world the title follows: the last one played.
    var lastWorld: Int { Game.place(of: progress.level).world }
    /// The look of the title, Worlds and Pick a world screens: Bauhaus until the first picture is finished, then the
    /// world of the level the player is on (Dan, 2026-12-16).
    var menuTheme: WorldTheme { progress.collected.pictures > 0 ? GameData.shared.themes[lastWorld] : GameData.shared.menu }

    // MARK: - moving around

    /// Title → Play / Continue: the guided start's next level, or the choice of what's next.
    func continueGame() {
        if let g = progress.guidedNext { play(g) } else { openChoice(after: nil) }
    }
    /// The choice of the next painting, over everything (N24).
    func openChoice(after n: Int?) {
        #if DEBUG
        StallWatch.shared.mark("choice")
        #endif
        SaveStore.shared.update { _ = $0.picks() }
        playing = nil
        choosing = .some(n)
    }
    /// A painting picked from the choice: it opens at once.
    func choose(level k: Int) {
        guard progress.canPlay(k) else { return }
        lastPlayed = k
        scrollTarget = k
        SaveStore.shared.update { $0.setLevel(k) }
        choosing = nil
        playing = k
    }
    /// The choice closed without a pick: the gallery of rooms.
    func closeChoice() {
        choosing = nil
        if path.isEmpty || path.last == .choose { path = [.worlds] }
    }
    func openWorlds() { path = [.worlds] }
    /// Settings → Erase progress: everything back to a new player's start, on the title screen.
    func eraseProgress() {
        playing = nil
        path = []
        SaveStore.shared.erase()
        lastPlayed = 0
    }
    func openGallery(_ w: Int) {
        if path.last != .gallery(w) { path = [.worlds, .gallery(w)] }
    }
    func openChoose() { openChoice(after: nil) }

    func play(_ n: Int) {
        guard progress.canPlay(n) else { return }
        lastPlayed = n
        SaveStore.shared.update { $0.setLevel(n) }
        playing = n
    }

    /// After iOS ended the app in the background: back into the level that was open, over its world's gallery
    /// (it starts again from the beginning: a board mid-play isn't saved).
    func reopen(_ n: Int) {
        guard playing == nil, (0..<Game.levelCount).contains(n), progress.canPlay(n) else { return }
        path = [.worlds, .gallery(Game.place(of: n).world)]
        lastPlayed = n
        playing = n
    }

    /// From a level back to its world's gallery: the cover zooms back into the level's frame.
    func toGallery() {
        let w = Game.place(of: playing ?? lastPlayed).world
        openGallery(w)
        playing = nil
    }

    func restart() { generation += 1 }

    // MARK: - keyboard (N15)

    enum Key { case undo, pause, restart, next, gallery }
    /// The last menu shortcut pressed while a level is open, and a counter the level watches.
    private(set) var key: Key = .pause
    private(set) var keyTick = 0
    func press(_ k: Key) {
        guard playing != nil else { return }
        key = k; keyTick += 1
    }

    /// A level finished: keep its best stars (SaveStore) and tell Game Center the new totals.
    func won(_ n: Int, stars: Int) {
        SaveStore.shared.update { p in
            p.recordWin(n, stars: stars)
            // a new choice is dealt for after this one (unless the guided start goes on)
            if p.guidedNext == nil { p.deal(after: n) }
        }
        let t = SaveStore.shared.progress.collected
        GameCenter.shared.report(pictures: t.pictures, worlds: t.rooms)
    }

    /// "Next": during the guided start, its next level; after it, the choice of what to play next (N24).
    func next(after n: Int) {
        #if DEBUG
        StallWatch.shared.mark("next")
        #endif
        if let g = progress.guidedNext, g != n {
            lastPlayed = g
            scrollTarget = g
            SaveStore.shared.update { $0.setLevel(g) }
            playing = g
        } else {
            openChoice(after: n)
        }
    }
}

/// The whole app: the navigation stack and the level cover with its zoom.
struct RootView: View {
    @State var app: AppModel
    var autoplay = false, still = false, overlay = false
    @Namespace private var zoom
    /// The level open when the app last went away (kept on this device only, not in the synced save): if iOS ends
    /// the app in the background, that level comes back. (Scene state restoration wasn't reliable enough: iOS may
    /// end the app before it saves.)
    @AppStorage("sandfall-local-openLevel") private var openLevel = -1

    var body: some View {
        NavigationStack(path: $app.path) {
            TitleScreen(app: app)
                .navigationDestination(for: AppModel.Route.self) { r in
                    switch r {
                    case .worlds: WorldsScreen(app: app)
                    case .gallery(let w): GalleryScreen(app: app, world: w, zoom: zoom).id(w)   // a new wall per world: its own scroll
                    case .choose: WorldsScreen(app: app)
                    }
                }
        }
        .fullScreenCover(isPresented: Binding(get: { app.coverUp }, set: { if !$0 { app.playing = nil; app.choosing = nil } })) {
            ZStack {
                if let n = app.playing {
                    LevelScreen(n: n, app: app, autoplay: autoplay, still: still, overlay: overlay)
                        .id("\(n)-\(app.generation)")
                        .transition(.opacity)
                } else if let after = app.choosing {
                    PickScreen(app: app, after: after).transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: app.playing)
            .animation(.easeInOut(duration: 0.3), value: app.choosing == nil)
            .modifier(ZoomUnlessReduced(id: app.lastPlayed, zoom: zoom))
            // drags on the board are moves, never a dismissal
            .interactiveDismissDisabled()
        }
        .onChange(of: app.playing, initial: false) { _, n in openLevel = n ?? -1 }
        .onAppear {
            // not when a launch argument picked the level, nor in UI tests unless they're testing this
            let args = SandfallApp.args
            guard SandfallApp.boardLevel == nil, !args.contains("-fresh") || args.contains("-reopenTest"),
                  openLevel >= 0 else { return }
            app.reopen(openLevel)
        }
    }
}

/// The level zooms out of its gallery frame, unless Reduce Motion is on (the game's switch or the iPhone's): then it
/// comes up the plain way.
struct ZoomUnlessReduced: ViewModifier {
    let id: Int, zoom: Namespace.ID
    func body(content: Content) -> some View {
        if Settings.reduceMotion { content } else { content.navigationTransition(.zoom(sourceID: id, in: zoom)) }
    }
}
