import SandfallKit
import SwiftUI

/// One room (a world): a gallery wall of framed pictures in order. Finished pictures hang in full colour (tap to play
/// again), ones on offer in the choice are faint grey studies, the rest are empty frames (they come up in the choice
/// in their turn, N24); bonus levels hang in round frames. The room's heart is in the header.
struct GalleryScreen: View {
    let app: AppModel
    let world: Int
    let zoom: Namespace.ID
    @State private var key = false
    @State private var settings = false
    @State private var locked: Int?
    @State private var favorite: Int?
    @Environment(\.dynamicTypeSize) private var dynamicType

    /// The first picture of the row above `n`'s row (or the first row): where the wall scrolls to.
    static func rowAbove(_ n: Int, first: Int, cols: Int) -> Int {
        first + max((n - first) / cols - 1, 0) * cols
    }

    var body: some View {
        let theme = GameData.shared.themes[world], p = app.progress
        let levels = Array(Game.levels(inWorld: world)), first = Game.start(of: world)
        let nextUp = p.roomNext(world).flatMap { p.canPlay($0) ? $0 : nil }
        let here = Game.place(of: app.lastPlayed).world == world ? app.lastPlayed : (nextUp ?? first)
        GeometryReader { geo in
            let cols = geo.size.width > 1200 ? 8 : geo.size.width > 900 ? 6 : geo.size.width > 600 ? 5 : dynamicType.isAccessibilitySize ? 2 : 3
            ScrollViewReader { scroll in
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: cols), spacing: 18) {
                        ForEach(levels, id: \.self) { n in
                            frame(n, theme: theme, progress: p, next: n == nextUp)
                                .id(n)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                    Color.clear.frame(height: 24)
                }
                .scrollIndicators(.hidden)
                .contentMargins(.top, 10, for: .scrollContent)
                // whole rows only: the row above the picture you're on sits right under the header (centring the
                // picture left a row half under it). After the grid has laid out.
                .onAppear { Task { @MainActor in scroll.scrollTo(Self.rowAbove(here, first: first, cols: cols), anchor: .top) } }
                // Next level inside the open level: move the wall behind it, at once, so closing zooms back into the
                // right frame without the gallery sliding during the zoom
                .onChange(of: app.scrollTarget) { _, n in
                    guard let n else { return }
                    var t = Transaction(); t.disablesAnimations = true
                    withTransaction(t) { scroll.scrollTo(Self.rowAbove(n, first: first, cols: cols), anchor: .top) }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) { header(theme: theme, progress: p, width: geo.size.width) }
            .safeAreaInset(edge: .bottom, spacing: 0) { footer(theme: theme) }
        }
        .background(theme.page.color.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
        .sheet(isPresented: $settings) { SettingsSheet(app: app) }
        .sheet(item: Binding(get: { locked.map(LockedLevel.init) }, set: { locked = $0?.n })) { l in
            LockedSheet(n: l.n, theme: theme, favorite: favorite == world, heart: { toggleHeart() })
                .presentationDetents([.height(300)])
        }
        .onAppear { favorite = app.progress.favorite }
    }

    // MARK: - header

    private func header(theme: WorldTheme, progress p: GameProgress, width: Double) -> some View {
        let done = p.doneCount(inWorld: world)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                Button { app.openWorlds() } label: { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Gallery")
                    .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                    .tint(theme.fg)
                VStack(alignment: .leading, spacing: 2) {
                    StyledText(text: "Room \(world + 1)", part: "kicker", theme: theme, width: width, relativeTo: .caption)
                    StyledText(text: theme.name, part: "galleryName", theme: theme, width: width)
                        .lineLimit(2).minimumScaleFactor(0.6)
                        .accessibilityAddTraits(.isHeader)
                    StyledText(text: "\(theme.movement) · \(theme.years)", part: "galleryMovement", theme: theme, width: width, relativeTo: .caption)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 6)
                Button { toggleHeart() } label: {
                    Image(systemName: favorite == world ? "heart.fill" : "heart")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(favorite == world ? Color(red: 0.76, green: 0.27, blue: 0.25) : theme.fg)
                }
                .accessibilityLabel(favorite == world ? "Your favourite room" : "Make this your favourite room")
                .accessibilityIdentifier("room-heart")
                .buttonStyle(.glass).buttonBorderShape(.circle)
                .tint(theme.fg)
                Text("\(done) / \(Game.size(of: world))")
                    .font(theme.label(size: 15, relativeTo: .subheadline)).monospacedDigit()
                    .foregroundStyle(theme.fg)
                    .accessibilityLabel("\(done) of \(Game.size(of: world)) done")
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.fg.opacity(0.12))
                    Capsule().fill(theme.accent).frame(width: max(4, g.size.width * Double(done) / Double(Game.size(of: world))))
                }
            }
            .frame(height: 4)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 10)
        // a header pinned over the wall: it grows with the text up to the largest non-accessibility size
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(theme.page.color.ignoresSafeArea(edges: .top))
    }

    private func toggleHeart() {
        let on = favorite != world
        Haptics.shared.play(on ? .light : .tick)
        withAnimation(.snappy) { favorite = on ? world : nil }
        SaveStore.shared.update { $0.setFavorite(on ? world : nil); $0.markSeen("favNote") }
    }

    // MARK: - frames

    @ViewBuilder
    private func frame(_ n: Int, theme: WorldTheme, progress p: GameProgress, next: Bool) -> some View {
        let level = GameData.shared.level(n)
        let open = p.canPlay(n), done = p.isDone(n)
        let bonus = level.mode == .tilt
        let i = Game.place(of: n).index
        Button {
            if open || done { app.play(n) } else { locked = n }
        } label: {
            VStack(spacing: 6) {
                FrameArt(n: n, theme: theme, open: open, done: done, round: bonus, next: next)
                    .modifier(ZoomSource(n: n, zoom: zoom, round: bonus))
                HStack(spacing: 5) {
                    Text("\(i + 1)").monospacedDigit()
                    if bonus {
                        Image(systemName: "angle")
                            .imageScale(.small)
                        Text("TILT")
                            .font(theme.label(size: 9, relativeTo: .caption2)).tracking(theme.tracking("l-track", size: 9))
                    }
                    if done { Circle().fill(theme.fg).frame(width: 5, height: 5) }
                }
                .font(theme.bodyFont(size: 11, weight: 700, relativeTo: .caption2)).monospacedDigit()
                .foregroundStyle(next ? theme.fg : theme.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(frameLabel(n, level: level, open: open, done: done))
        .accessibilityIdentifier("frame-\(n)")
    }

    private func frameLabel(_ n: Int, level: Level, open: Bool, done: Bool) -> String {
        let i = Game.place(of: n).index + 1
        let kind = level.mode == .tilt ? ", bonus tilt level" : ""
        let name = open || done ? level.name : "still to come"
        let state = done ? "done" : open ? "in your choice now" : ""
        return "Picture \(i)\(kind), \(name)\(state.isEmpty ? "" : ", " + state)"
    }

    // MARK: - footer

    private func footer(theme: WorldTheme) -> some View {
        VStack(spacing: 10) {
            if key { Legend(theme: theme, world: world).transition(.opacity.combined(with: .move(edge: .bottom))) }
            HStack {
                Button(key ? "Hide key" : "Key") { withAnimation(.snappy) { key.toggle() } }
                Spacer()
                Button("Settings") { settings = true }
            }
            .font(theme.label(size: 13))
            .buttonStyle(.glass)
            .tint(theme.fg)
        }
        .padding(.horizontal, 18).padding(.bottom, 4)
    }
}

/// A picture in its frame, as the web gallery hangs it (`#mapBoard.gal .node .disc`): a pale mat (the surface mixed
/// with white) inside a 3-point ink frame with a soft shadow, the picture inset by a tenth. Finished pictures in
/// colour, ones in the choice as faint grey studies, the rest empty dashed frames. Bonus levels hang in round frames. The
/// next one has an accent frame and a ring that pulses outwards.
struct FrameArt: View {
    let n: Int, theme: WorldTheme
    let open: Bool, done: Bool, round: Bool, next: Bool
    private var reduceMotion: Bool { Settings.reduceMotion }
    @State private var pulse = false

    var body: some View {
        let shape = round ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 1))
        GeometryReader { g in
            let side = g.size.width
            ZStack {
                if open || done {
                    shape.fill(mat)
                    Thumbs.image(n).interpolation(.none).resizable()
                        .saturation(done ? 1 : 0).opacity(done ? 1 : 0.3)
                        .clipShape(shape)
                        .padding(side * 0.1)
                } else {
                    // still to come (N24): an empty frame, dashed, no lock
                    shape.fill(theme.fg.opacity(0.04))
                    shape.stroke(theme.fg.opacity(0.22), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).padding(1)
                }
            }
            .overlay {
                if open || done { shape.stroke(next ? theme.accent : theme.fg, lineWidth: 3).padding(-1.5) }
            }
            .background {
                if next && !reduceMotion {
                    shape.stroke(theme.accent.opacity(pulse ? 0 : 0.8), lineWidth: pulse ? 1 : 3)
                        .padding(pulse ? -14 : -3)
                }
            }
            .shadow(color: open || done ? .black.opacity(0.25) : .clear, radius: 5, y: 5)
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear {
            guard next, !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) { pulse = true }
        }
    }

    /// `color-mix(in srgb, var(--surface) 80%, #fff)`
    private var mat: Color {
        let s = RGBA(css: theme.tokens["surface"] ?? "") ?? theme.page
        return s.mixed(with: RGBA(hex: 0xffffff), 0.2).color
    }
}

/// What the frame states and badges mean (behind the Key button).
struct Legend: View {
    let theme: WorldTheme, world: Int
    var body: some View {
        let modes = Set(Game.levels(inWorld: world).map { GameData.shared.level($0).mode })
        ViewThatFits {
            HStack(spacing: 16) { items(modes) }
            VStack(alignment: .leading, spacing: 6) { items(modes) }
        }
        .font(theme.bodyFont(size: 13, relativeTo: .footnote))
        .foregroundStyle(theme.fg)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(theme.surface))
    }
    @ViewBuilder private func items(_ modes: Set<Mode>) -> some View {
        Label { Text("Finished") } icon: { Circle().fill(theme.fg).frame(width: 6, height: 6) }
        Label { Text("In your choice now") } icon: { RoundedRectangle(cornerRadius: 2).strokeBorder(theme.accent, lineWidth: 2).frame(width: 12, height: 12) }
        Label { Text("Still to come") } icon: { RoundedRectangle(cornerRadius: 2).strokeBorder(theme.fg.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [3, 2])).frame(width: 12, height: 12) }
        if modes.contains(.tilt) { Label("Tilt", systemImage: "angle") }
    }
}

struct LockedLevel: Identifiable { let n: Int; var id: Int { n } }

/// A frame still to come (N24): its painting comes up in the choice in its turn; hearting the room brings it sooner.
struct LockedSheet: View {
    let n: Int, theme: WorldTheme
    let favorite: Bool
    let heart: () -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let (w, i) = Game.place(of: n)
        VStack(alignment: .leading, spacing: 12) {
            ThemeKicker(text: "\(GameData.shared.themes[w].name) · Painting \(i + 1)", theme: theme)
            ThemeHeading(text: "Still to come", theme: theme, size: 28)
            Text(favorite ? "This is your favourite room, so one of its paintings is always in your choice of what's next. This one comes up in its turn."
                 : "This painting comes up in your choice of what's next, in its turn. Heart the room and one of its paintings will always be there.")
                .font(theme.bodyFont(size: 16)).foregroundStyle(theme.fg)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                if !favorite {
                    ThemeButton(title: "Heart this room", theme: theme, primary: true) { heart(); dismiss() }
                        .accessibilityIdentifier("sheet-heart")
                }
                ThemeButton(title: "OK", theme: theme) { dismiss() }
            }
        }
        .padding(24)
        .presentationBackground(theme.page.color)
    }
}

private struct ZoomSource: ViewModifier {
    let n: Int, zoom: Namespace.ID, round: Bool
    func body(content: Content) -> some View {
        if round { content.matchedTransitionSource(id: n, in: zoom) }
        else { content.matchedTransitionSource(id: n, in: zoom) { $0.clipShape(RoundedRectangle(cornerRadius: 1)) } }
    }
}
