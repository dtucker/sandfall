import SandfallKit
import StoreKit
import SwiftUI

/// A level: the header pinned to the top (gallery, world and level, undo, pause), the board anchored to the bottom,
/// the pause sheet, first-time tips, and the win card. Bonus levels add the lab's tool bar under the board.
struct LevelScreen: View {
    let n: Int
    let app: AppModel
    var autoplay = false, still = false, overlay = false

    @State private var main: BoardMotion?
    @State private var bonus: BonusMotion?

    var body: some View {
        // the game is built once per level (and per restart: the parent gives each its own identity)
        ZStack {
            if let main { MainLevelScreen(motion: main, app: app, still: still, overlay: overlay) }
            else if let bonus { BonusLevelScreen(motion: bonus, app: app, still: still, overlay: overlay) }
            else { GameData.shared.theme(level: n).page.color.ignoresSafeArea() }
        }
        .onAppear {
            guard main == nil && bonus == nil else { return }
            let mode = GameData.shared.level(n).mode
            if mode == .pour || mode == .tilt { bonus = BonusMotion(level: n, autoplay: autoplay) }
            else { main = BoardMotion(scene: BoardScene(level: n), autoplay: autoplay) }
        }
    }

    /// Cards over the board (tips, the win card) are never wider than this: on iPad they sit centred instead of
    /// stretching edge to edge (N15).
    static let cardWidth = 560.0

    /// Debug `-win`: show the win card over the level as it starts (theme screenshots, N12).
    static let showWin = SandfallApp.args.contains("-win")
    /// Debug `-notips`: no first-time tips or hints (App Store screenshots).
    static let noTips = SandfallApp.args.contains("-notips")

    /// The tip shown once per kind of level (`INTROS`), keyed as the web's `sandfall-seen`.
    static func tip(for mode: Mode) -> (key: String, text: String)? {
        switch mode {
        case .belt: ("belt", "Tap a jar to send it onto the belt. It drinks its own color from above.")
        case .slide: ("slide", "Drag a jar to slide it. Jars on the top edge drink the sand above.")
        case .blocks: ("pots", "Drag a pot up to the top edge, under its own color.")
        case .pour: ("pour", "Pick a color, then hold on the glass to pour it in.")
        case .tilt: ("tilt", "Tilt your phone to roll the pot under its colour. Go easy near the ends.")
        }
    }
    /// Marks a tip seen; true if it hadn't been.
    static func firstTime(_ key: String) -> Bool {
        if SaveStore.shared.progress.hasSeen(key) { return false }
        SaveStore.shared.update { $0.markSeen(key) }
        return true
    }

    static let howTo: [Mode: (title: String, text: String)] = [
        .belt: ("Conveyor belt", "Tap the front jar in a line to put it on the belt. Jars ride left to right and drink sand of their color from the picture right above them, looping around until they're full. A jar that makes a whole trip without finding much of its color goes back to the end of its line. The dots show how much room is left on the belt."),
        .slide: ("Slide puzzle", "Drag a jar along a row or column; it pushes any jars in its way and settles into the nearest space when you let go. A jar pressed against the top edge drinks the sand right above its glass, even while you slide it along. The lit strip under the picture shows exactly where each one is drinking. An opening can also pull its own color from a little way up through other colors; the higher it is, the slower it comes."),
        .blocks: ("Shaped pots", "Every shape is a pot of one color. Drag it anywhere; it slides along whatever it bumps and settles into the nearest space when you let go. Push a pot up against the top edge and it fills through every cell that touches the picture. A full pot lifts away and frees its space."),
        .pour: ("Pour the picture", "Pick a color, then hold on the glass to pour from the spout. Build up from the bottom. The poke stick drags sand down into points."),
        .tilt: ("Tilt the pot", "Tilt your phone to roll the pot along the rail; it drinks its own colour from the picture above. Hit an end too fast and it breaks. No tilt? Hold the left or right side of the screen."),
    ]
}

// MARK: - the main modes

struct MainLevelScreen: View {
    let motion: BoardMotion
    let app: AppModel
    let still: Bool, overlay: Bool
    @State private var pause = false
    @State private var tip: String?
    /// The keepsake video of this win (N14), once it's made (about a second after the win card shows).
    @State private var video: URL?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let theme = motion.scene.theme, level = motion.board.level
        ZStack(alignment: .top) {
            theme.page.color.ignoresSafeArea()
            BoardView(motion: motion, still: still)
                .padding(.top, LevelHeader.height)
            VStack(spacing: 8) {
                LevelHeader(level: level, theme: theme, canUndo: motion.status.canUndo, showUndo: true,
                            gallery: { app.toGallery() }, undo: { motion.undo() }, pause: { pause = true })
                if let tip, !motion.status.moved, !motion.status.won, !LevelScreen.showWin { TipCard(text: tip) { self.tip = nil } }
            }
            #if DEBUG
            if overlay { FrameOverlay(stats: motion.stats).padding(.top, LevelHeader.height) }
            #endif
            if motion.status.won || LevelScreen.showWin {
                WinCard(theme: theme, title: winTitle, message: winMessage, picture: motion.scene.pictureImage,
                        video: video, pictureName: level.name,
                        next: { app.next(after: level.n) },
                        gallery: { app.toGallery() }, replay: { restart() })
            }
        }
        .sheet(isPresented: $pause) {
            PauseSheet(theme: theme, mode: level.mode, restart: { pause = false; restart() }, gallery: { pause = false; app.toGallery() })
        }
        .onChange(of: app.keyTick) { _, _ in
            switch app.key {
            case .undo: if motion.status.canUndo && !pause { motion.undo() }
            case .pause: pause.toggle()
            case .restart: pause = false; restart()
            case .next: if motion.status.won || LevelScreen.showWin { app.next(after: level.n) }
            case .gallery: pause = false; app.toGallery()
            }
        }
        .preferredColorScheme(theme.colorScheme)
        // frozen while paused, and whenever the app isn't in front (Control Center, a call, the app switcher)
        .onChange(of: pause) { _, p in motion.paused = p || phase != .active }
        .onChange(of: phase) { _, p in motion.paused = pause || p != .active }
        .onChange(of: motion.status.won) { _, w in
            guard w else { return }
            app.won(level.n, stars: stars)
            WidgetPublisher.publish(motion.scene)
            makeKeepsake()
        }
        .onAppear {
            if !still && !LevelScreen.noTips, let t = LevelScreen.tip(for: level.mode), LevelScreen.firstTime(t.key) {
                tip = t.text
                // first level of each tray type, and the very first level: point at a move until one is made
                motion.hintOn = true
            }
            if level.n == 0 && !still && !LevelScreen.noTips { motion.hintOn = true }
        }
    }

    /// Stars stay quiet (Dan doesn't care about them), but the card says when a level was played perfectly.
    private var stars: Int {
        let used = motion.board.level.mode == .belt ? motion.board.jarsUsed : motion.board.moves
        let par = motion.board.level.par ?? [Int.max, Int.max]
        return used <= par[0] ? 3 : used <= par[1] ? 2 : 1
    }
    private var winTitle: String { stars >= 3 ? "Perfect" : "Done" }
    private var winMessage: String { stars >= 3 ? "Every jar filled, nothing wasted." : "Every jar filled." }

    private func restart() { app.restart() }

    private func makeKeepsake() {
        let theme = motion.scene.theme
        guard let spec = motion.keepsake.spec(scene: motion.scene, title: motion.board.level.name,
                                              subtitle: "\(theme.name) · Sandfall") else { return }
        Task { video = try? await KeepsakeVideo.make(spec) }
    }
}

// MARK: - the bonus modes

struct BonusLevelScreen: View {
    let motion: BonusMotion
    let app: AppModel
    let still: Bool, overlay: Bool
    @State private var pause = false
    @State private var tip: String?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let theme = motion.theme, level = GameData.shared.level(motion.n)
        ZStack(alignment: .top) {
            theme.page.color.ignoresSafeArea()
            BonusBoardView(motion: motion, still: still)
                .padding(.top, LevelHeader.height + 24)   // under the header and the status line
            VStack(spacing: 8) {
                LevelHeader(level: level, theme: theme, canUndo: false, showUndo: false,
                            gallery: { app.toGallery() }, undo: {}, pause: { pause = true })
                TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                    Text(motion.statusLine).font(.caption).monospacedDigit().foregroundStyle(theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
                }
                if let tip, !motion.status.moved, !motion.status.won { TipCard(text: tip) { self.tip = nil } }
            }
            VStack { Spacer(); BonusTools(motion: motion, theme: theme, restart: restart).padding(.bottom, 12) }
            #if DEBUG
            if overlay { FrameOverlay(stats: motion.stats).padding(.top, LevelHeader.height) }
            #endif
            if motion.status.won { bonusResult(theme) }
        }
        .sheet(isPresented: $pause) {
            PauseSheet(theme: theme, mode: level.mode, restart: { pause = false; restart() }, gallery: { pause = false; app.toGallery() })
        }
        .onChange(of: app.keyTick) { _, _ in
            switch app.key {
            case .undo: break
            case .pause: pause.toggle()
            case .restart: pause = false; restart()
            case .next: if motion.status.won && bonusStars != nil { app.next(after: motion.n) }
            case .gallery: pause = false; app.toGallery()
            }
        }
        .preferredColorScheme(theme.colorScheme)
        // frozen while paused, and whenever the app isn't in front (Control Center, a call, the app switcher)
        .onChange(of: pause) { _, p in motion.paused = p || phase != .active }
        .onChange(of: phase) { _, p in motion.paused = pause || p != .active }
        .onChange(of: motion.status.won) { _, w in if w, let s = bonusStars { app.won(motion.n, stars: s) } }
        .onAppear { if !still && !LevelScreen.noTips, let t = LevelScreen.tip(for: level.mode), LevelScreen.firstTime(t.key) { tip = t.text } }
    }

    /// Stars for a finished bonus level (nil for a broken tilt pot: that's not a finish).
    private var bonusStars: Int? {
        switch motion.kind {
        case .pour(let b): return b.result?.stars ?? 1
        case .tilt(let b): return b.broke ? nil : (b.result?.stars ?? 1)
        }
    }

    @ViewBuilder private func bonusResult(_ theme: WorldTheme) -> some View {
        let n = motion.n
        switch motion.kind {
        case .pour(let b):
            let pct = Int(((b.result?.score ?? b.score) * 100).rounded())
            WinCard(theme: theme, title: pct >= 84 ? "Perfect" : "Done", message: "\(pct)% of the picture matches.", picture: nil,
                    next: { app.next(after: n) }, gallery: { app.toGallery() }, replay: restart)
        case .tilt(let b):
            if b.broke {
                WinCard(theme: theme, title: "Crash!", message: "The pot hit the end of the rail too fast and broke. Tilt more gently near the ends.",
                        picture: nil, nextTitle: "Start over", finish: false, next: restart, gallery: { app.toGallery() }, replay: nil)
            } else {
                WinCard(theme: theme, title: "Done", message: "Every pot filled.", picture: nil,
                        next: { app.next(after: n) }, gallery: { app.toGallery() }, replay: restart)
            }
        }
    }

    private func restart() { app.restart() }
}

/// The lab's tool bar: colour jars (fill shows what's left), Poke stick and Done for pour; Send back and Restart
/// for tilt.
struct BonusTools: View {
    let motion: BonusMotion
    let theme: WorldTheme
    let restart: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { _ in
            switch motion.kind {
            case .pour(let b): pourTools(b)
            case .tilt: HStack(spacing: 12) {
                Button("Send back") { motion.sendBack() }
                Button("Restart", action: restart)
            }
            .buttonStyle(.glass).controlSize(.large)
            }
        }
    }

    @ViewBuilder private func pourTools(_ b: PourBoard) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ForEach(0..<b.left.count, id: \.self) { c in
                    let need = max(1, motion.need[c]), left = b.left[c]
                    Button { motion.select(c) } label: {
                        PourJar(colour: motion.colour(c), paper: theme.cv("paper"), ink: theme.fg,
                                left: Double(left) / Double(need), selected: b.selected == c && motion.tool == .pour,
                                accent: theme.accent)
                    }
                    .buttonStyle(.plain)
                    .disabled(left <= 0)
                    .accessibilityLabel("\(ColourNames.name(motion.colour(c))) sand, \(left <= 0 ? "all poured" : "\(Int((100 * Double(left) / Double(need)).rounded()))% left")")
                    .accessibilityHint("Pour this color")
                }
            }
            HStack(spacing: 12) {
                Button(motion.tool == .poke ? "Pour" : "Poke stick") { motion.tool = motion.tool == .poke ? .pour : .poke; Sound.shared.tick() }
                Button("Done") { motion.finishPour() }
            }
            .buttonStyle(.glass).controlSize(.large)
        }
    }
}

// MARK: - pieces

/// A pour colour as a little jar (N15 feedback): its lid always in its colour, so even an empty jar says which
/// colour it was; tinted glass; the sand inside shows what's left to pour. While any is left, at least a sliver
/// shows, so the last bit never looks gone. Poured out, the jar fades back.
struct PourJar: View {
    let colour: RGBA, paper: RGBA, ink: Color
    /// Share of the colour still to pour, 0...1.
    let left: Double
    let selected: Bool
    let accent: Color

    var body: some View {
        let shown = left <= 0 ? 0 : max(0.14, min(1, left))
        Canvas { g, size in
            let w = size.width, h = size.height, lidH = 9.0, bodyTop = lidH + 2
            let body = BonusChrome.jar(1, bodyTop, w - 2, h - bodyTop - 1)
            g.fill(body, with: .color(paper.mixed(with: colour, 0.22).color))
            g.drawLayer { s in
                s.clip(to: body)
                let bh = h - bodyTop - 1, top = bodyTop + bh * (1 - shown)
                s.fill(Path(CGRect(x: 0, y: top, width: w, height: h - top)), with: .color(colour.color))
                // a lighter rim on the sand's surface, and the glass highlight
                if shown > 0 { s.fill(Path(CGRect(x: 0, y: top, width: w, height: 2)), with: .color(.white.opacity(0.35))) }
                s.fill(Path(roundedRect: CGRect(x: w * 0.16, y: bodyTop + bh * 0.14, width: max(2, w * 0.09), height: bh * 0.5), cornerRadius: 2),
                       with: .color(.white.opacity(0.45)))
            }
            g.stroke(body, with: .color(ink.opacity(0.7)), lineWidth: 1.5)
            let lid = Path(roundedRect: CGRect(x: w * 0.14, y: 1, width: w * 0.72, height: lidH), cornerRadius: 3)
            g.fill(lid, with: .color(colour.color)); g.stroke(lid, with: .color(ink.opacity(0.7)), lineWidth: 1.5)
        }
        .frame(width: 46, height: 66)
        .opacity(left <= 0 ? 0.45 : 1)
        .padding(3)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(accent, lineWidth: selected ? 3 : 0))
    }
}

/// The header: gallery button, world and level, undo, pause. Pinned to the top in the same place on every level.
struct LevelHeader: View {
    /// Room the header takes above the board (the web's HUD row).
    static let height = 62.0
    let level: Level, theme: WorldTheme
    let canUndo: Bool, showUndo: Bool
    let gallery: () -> Void, undo: () -> Void, pause: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: gallery) { Image(systemName: "square.grid.2x2").font(.title3) }
                .accessibilityLabel("Gallery")
                .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
            VStack(alignment: .leading, spacing: 1) {
                // one line each at any width: the name shrinks before it would wrap or clip (QUALITY 4)
                StyledText(text: "World \(Game.place(of: level.n).world + 1) · Level \(Game.place(of: level.n).index + 1)",
                           part: "levelKicker", theme: theme, size: 11, relativeTo: .caption)
                    .lineLimit(1).minimumScaleFactor(0.7)
                StyledText(text: level.name, part: "levelName", theme: theme, size: 24).lineLimit(1).minimumScaleFactor(0.5)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 4)
            if showUndo {
                Button(action: undo) { Image(systemName: "arrow.uturn.backward").font(.title3) }
                    .disabled(!canUndo)
                    .accessibilityLabel("Undo")
                    .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
            }
            Button(action: pause) { Image(systemName: "pause.fill").font(.title3) }
                .accessibilityLabel("Pause")
                .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
        }
        .tint(theme.fg)
        .padding(.horizontal, 12)
        .frame(height: LevelHeader.height)
        // the HUD row has a fixed height above the board
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// A first-time tip, floating under the header until the first move (or a tap on the cross).
struct TipCard: View {
    let text: String
    let dismiss: () -> Void
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "hand.point.up.left.fill").foregroundStyle(.orange)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: dismiss) { Image(systemName: "xmark").font(.footnote.weight(.bold)) }
                .accessibilityLabel("Dismiss tip").buttonStyle(.plain)
        }
        .padding(14)
        .glassEffect(in: RoundedRectangle(cornerRadius: 18))
        .frame(maxWidth: LevelScreen.cardWidth)
        .padding(.horizontal, 12)
    }
}

/// Paused: Resume, Restart level, How to play, Settings, Back to gallery. A sheet: swipe down to resume.
struct PauseSheet: View {
    let theme: WorldTheme, mode: Mode
    let restart: () -> Void, gallery: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var howTo = false
    @State private var settings = false
    /// How far the sheet rises: tall enough for the heading and all five buttons, growing with the text size, so
    /// nothing is cut off on any device (N15). A fixed number, not a measurement: measuring the content and resizing
    /// the sheet to it fed back into itself and hung the UI tests. With very large text it opens full height and
    /// scrolls.
    @ScaledMetric(relativeTo: .body) private var sheetH = 470.0

    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 12) {
            ThemeHeading(text: "Paused", theme: theme, size: 30).padding(.bottom, 4)
            Button { dismiss() } label: { Text("Resume").frame(maxWidth: .infinity) }
                .buttonStyle(.glassProminent).tint(theme.accent)
            Group {
                Button { restart() } label: { Text("Restart level").frame(maxWidth: .infinity) }
                Button { howTo = true } label: { Text("How to play").frame(maxWidth: .infinity) }
                Button { settings = true } label: { Text("Settings").frame(maxWidth: .infinity) }
                Button { gallery() } label: { Text("Back to gallery").frame(maxWidth: .infinity) }
            }
            .buttonStyle(.glass)
        }
        .controlSize(.large)
        .padding(24)
        .padding(.top, 8) }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(sheetH), .large])
        .sheet(isPresented: $howTo) {
            let h = LevelScreen.howTo[mode]!
            VStack(alignment: .leading, spacing: 14) {
                ThemeHeading(text: h.title, theme: theme, size: 26)
                Text(h.text).font(.body)
                Button { howTo = false } label: { Text("Got it").frame(maxWidth: .infinity) }.buttonStyle(.glassProminent).tint(theme.accent)
            }
            .padding(24).presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $settings) { SettingsSheet().presentationDetents([.medium]) }
    }
}

/// Settings, a native form: sound and haptics; colour patterns and reduce motion (which start from the iPhone's
/// own accessibility settings); tips; Game Center; where progress is kept.
struct SettingsSheet: View {
    @State private var sound = Settings.sound
    @State private var haptics = Settings.hapticStrength
    @State private var patterns = Settings.patterns
    @State private var reduceMotion = Settings.reduceMotion
    @State private var tipsReset = false
    @Environment(\.dismiss) private var dismiss

    static var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "1.0") (\(i?["CFBundleVersion"] as? String ?? "1"))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $sound) {
                        Text("Sound")
                        Text("Plays at your phone's volume, even in Silent mode.")
                    }
                        .onChange(of: sound) { _, v in Settings.sound = v; if !v { Sound.shared.pour(0) } }
                        .accessibilityIdentifier("setting-sound")
                    Picker("Haptics", selection: $haptics) {
                        ForEach(Settings.HapticStrength.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .onChange(of: haptics) { _, v in
                        Settings.hapticStrength = v
                        if v == .off { Haptics.shared.flow(0) } else { Haptics.shared.play(.medium) }
                    }
                    .accessibilityIdentifier("setting-haptics")
                }
                Section {
                    Toggle(isOn: $patterns) {
                        Text("Colour patterns")
                        Text("Adds a texture to each colour of sand, for telling colours apart.")
                    }
                    .onChange(of: patterns) { _, v in Settings.patterns = v }
                    .accessibilityIdentifier("setting-patterns")
                    Toggle(isOn: $reduceMotion) {
                        Text("Reduce motion")
                        Text("No zooms, pulses or shakes. The sand still falls.")
                    }
                    .onChange(of: reduceMotion) { _, v in Settings.reduceMotion = v }
                    .accessibilityIdentifier("setting-motion")
                } header: {
                    Text("Seeing")
                } footer: {
                    Text("These start out matching Differentiate Without Color and Reduce Motion in the iPhone's Accessibility settings.")
                }
                Section {
                    Button(tipsReset ? "Tips will show again" : "Show tips again") {
                        SaveStore.shared.update { p in for k in ["belt", "slide", "pots", "pour", "tilt"] { p.forget(k) } }
                        tipsReset = true
                    }
                    .disabled(tipsReset)
                    if GameCenter.available {
                        Button("Game Center") { GameCenter.shared.showDashboard() }
                    }
                } footer: {
                    Text("Your progress is saved on this device and in iCloud. Sandfall has no ads, no tracking and no accounts.")
                }
                FeedbackSection()
                Section {
                    LabeledContent("Version", value: Self.version)
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

/// The card after a win: Next level first, then the gallery and replay, and sharing the picture.
struct WinCard: View {
    let theme: WorldTheme
    let title: String, message: String
    let picture: Image?
    /// The keepsake video (N14): shared in place of the still picture once it's ready. The share sheet's Save
    /// Video puts it in Photos.
    var video: URL? = nil
    var pictureName = ""
    var nextTitle = "Next level"
    /// False on cards that aren't a finish (a broken tilt pot): no rating ask there.
    var finish = true
    let next: () -> Void, gallery: () -> Void
    let replay: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var dynamicType
    /// Apple's review prompt (N16b), asked for at most once per version, after a few pictures: `Support`.
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack { Spacer()
            VStack(alignment: .leading, spacing: 14) {
                ThemeHeading(text: title, theme: theme, size: 34).dynamicTypeSize(...DynamicTypeSize.accessibility1)
                Text(message).font(.body.weight(.semibold)).foregroundStyle(theme.fg)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: next) { Text(nextTitle).frame(maxWidth: .infinity) }
                    .buttonStyle(.glassProminent).tint(theme.accent).controlSize(.large)
                    .accessibilityIdentifier("next")
                // side by side, or one under another at the accessibility text sizes
                (dynamicType.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))) {
                    Button(action: gallery) { Text("Gallery").frame(maxWidth: .infinity) }
                    if let replay { Button(action: replay) { Text("Replay").frame(maxWidth: .infinity) } }
                    if let picture {
                        let label = Image(systemName: "square.and.arrow.up").frame(maxWidth: dynamicType.isAccessibilitySize ? .infinity : 44)
                        let name = pictureName.isEmpty ? title : pictureName
                        if let video {
                            ShareLink(item: video, preview: SharePreview(name, image: picture)) { label }
                                .accessibilityLabel("Share a video of the picture, or save it to Photos")
                        } else {
                            ShareLink(item: picture, preview: SharePreview(name, image: picture)) { label }
                                .accessibilityLabel("Share the picture")
                        }
                    }
                }
                .buttonStyle(.glass).controlSize(.large)
            }
            .padding(22)
            // tinted with the world's surface, so its words read on any picture (dark worlds over bright sand too)
            .glassEffect(.regular.tint(theme.surface.opacity(0.85)), in: RoundedRectangle(cornerRadius: 30))
            .frame(maxWidth: LevelScreen.cardWidth)
            .padding(.horizontal, 12).padding(.bottom, 8)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .overlay(alignment: .topLeading) { RatingAskMarker() }
        .onAppear { if finish { Support.askForRatingIfDue(requestReview) } }
    }
}
