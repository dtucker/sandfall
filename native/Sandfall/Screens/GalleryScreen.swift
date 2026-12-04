import SandfallKit
import SwiftUI

/// One world: a gallery wall of framed pictures in order (the web's `renderMap`, world view). Finished pictures hang
/// in full colour, ones you can play are faint grey studies, locked frames are empty; bonus levels hang in round
/// frames. The next picture to play glows. At the end, the way to the next world. Tapping a picture zooms into it.
struct GalleryScreen: View {
    let app: AppModel
    let world: Int
    let zoom: Namespace.ID
    @State private var key = false
    @State private var settings = false
    @State private var locked: Int?
    @Environment(\.dynamicTypeSize) private var dynamicType

    /// The first picture of the row above `n`'s row (or the first row): where the wall scrolls to.
    static func rowAbove(_ n: Int, first: Int, cols: Int) -> Int {
        first + max((n - first) / cols - 1, 0) * cols
    }

    var body: some View {
        let theme = GameData.shared.themes[world], p = app.progress
        let first = world * Game.levelsPerWorld
        let levels = Array(first..<(first + Game.levelsPerWorld))
        let nextUp = levels.first { p.isOpen($0) && !p.isDone($0) && !GameProgress.isSide($0) }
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
                    gate(theme: theme, progress: p)
                        .padding(.horizontal, 18).padding(.top, 26).padding(.bottom, 24)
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
        .sheet(isPresented: $settings) { SettingsSheet() }
        .sheet(item: Binding(get: { locked.map(LockedLevel.init) }, set: { locked = $0?.n })) { l in
            LockedSheet(n: l.n, progress: p, theme: theme).presentationDetents([.height(250)])
        }
    }

    // MARK: - header

    private func header(theme: WorldTheme, progress p: GameProgress, width: Double) -> some View {
        let done = p.doneCount(inWorld: world)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                Button { app.openWorlds() } label: { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                    .accessibilityLabel("Worlds")
                    .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                    .tint(theme.fg)
                VStack(alignment: .leading, spacing: 2) {
                    StyledText(text: "World \(worldNumber(p))", part: "kicker", theme: theme, width: width, relativeTo: .caption)
                    StyledText(text: theme.name, part: "galleryName", theme: theme, width: width)
                        .lineLimit(2).minimumScaleFactor(0.6)
                        .accessibilityAddTraits(.isHeader)
                    StyledText(text: "\(theme.movement) · \(theme.years)", part: "galleryMovement", theme: theme, width: width, relativeTo: .caption)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 6)
                Text("\(done) / \(Game.levelsPerWorld)")
                    .font(theme.label(size: 15, relativeTo: .subheadline)).monospacedDigit()
                    .foregroundStyle(theme.fg)
                    .accessibilityLabel("\(done) of \(Game.levelsPerWorld) done")
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.fg.opacity(0.12))
                    Capsule().fill(theme.accent).frame(width: max(4, g.size.width * Double(done) / Double(Game.levelsPerWorld)))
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

    /// Worlds are numbered in the order this player found them.
    private func worldNumber(_ p: GameProgress) -> Int { (p.order.firstIndex(of: world) ?? world) + 1 }

    // MARK: - frames

    @ViewBuilder
    private func frame(_ n: Int, theme: WorldTheme, progress p: GameProgress, next: Bool) -> some View {
        let level = GameData.shared.level(n)
        let open = p.isOpen(n), done = p.isDone(n)
        let bonus = level.mode == .pour || level.mode == .tilt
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
                        Image(systemName: level.mode == .pour ? "line.3.horizontal.decrease" : "angle")
                            .imageScale(.small)
                        Text(level.mode == .pour ? "POUR" : "TILT")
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
        let kind = level.mode == .pour ? ", bonus pour level" : level.mode == .tilt ? ", bonus tilt level" : ""
        let name = open || done ? level.name : "locked"
        let state = done ? "done" : open ? "not played yet" : ""
        return "Picture \(i)\(kind), \(name)\(state.isEmpty ? "" : ", " + state)"
    }

    // MARK: - the end of the road

    @ViewBuilder
    private func gate(theme: WorldTheme, progress p: GameProgress) -> some View {
        let finished = p.isWorldDone(world), owed = p.picksOwed > 0, left = p.lockedWorlds.count
        let ready = finished && owed
        let (icon, title, sub): (String, String, String) =
            left == 0 ? ("star.fill", "Every world found", "\(p.totals.pictures.formatted()) of \(Game.levelCount.formatted()) pictures done")
            : ready ? ("chevron.right", "Pick your next world", "Choose from \(min(3, left)) you haven't seen")
            : finished ? ("checkmark", "World finished", "Finish another world to pick the next one")
            : ("lock.fill", "A new world waits", "Finish the last picture to pick it")
        let card = HStack(spacing: 14) {
            Image(systemName: icon).font(.headline)
                .frame(width: 40, height: 40)
                .background(Circle().fill(ready ? theme.onAccent.opacity(0.18) : theme.fg.opacity(0.08)))
            VStack(alignment: .leading, spacing: 2) {
                Text(theme.headingUppercase ? title.uppercased() : title)
                    .font(theme.font("display", weight: theme.headingWeight, size: 19, relativeTo: .headline))
                Text(sub).font(theme.bodyFont(size: 14, relativeTo: .subheadline)).opacity(0.85)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(ready ? theme.onAccent : theme.fg)
        .padding(18)
        .frame(maxWidth: 560)
        .background(RoundedRectangle(cornerRadius: min(theme.radius("radius"), 22)).fill(ready ? theme.accent : theme.surface))
        .frame(maxWidth: .infinity)
        if ready {
            Button { app.openChoose() } label: { card }.buttonStyle(PressStyle())
                .accessibilityIdentifier("pick-world")
        } else {
            card.accessibilityElement(children: .combine)
        }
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
/// colour, open ones as faint grey studies, locked frames empty with a lock. Bonus levels hang in round frames. The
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
                    shape.fill(theme.fg.opacity(0.05))
                    shape.stroke(theme.fg.opacity(0.18), lineWidth: 2).padding(1)
                    Image(systemName: "lock").font(.footnote).foregroundStyle(theme.fg.opacity(0.3))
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
        let modes = Set((0..<Game.levelsPerWorld).map { GameData.shared.level(world * Game.levelsPerWorld + $0).mode })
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
        Label { Text("Play next") } icon: { RoundedRectangle(cornerRadius: 2).strokeBorder(theme.accent, lineWidth: 2).frame(width: 12, height: 12) }
        Label("Locked", systemImage: "lock")
        if modes.contains(.pour) { Label("Pour", systemImage: "line.3.horizontal.decrease") }
        if modes.contains(.tilt) { Label("Tilt", systemImage: "angle") }
    }
}

struct LockedLevel: Identifiable { let n: Int; var id: Int { n } }

/// Why a locked frame is locked (the web's level sheet, for locked levels).
struct LockedSheet: View {
    let n: Int, progress: GameProgress, theme: WorldTheme
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let (w, i) = Game.place(of: n)
        let parent = GameProgress.parent(of: n)
        let why = !progress.isWorldOpen(w) ? "Finish a world to pick this one."
            : parent >= 0 ? "Finish picture \(Game.place(of: parent).index + 1) to open this one." : ""
        VStack(alignment: .leading, spacing: 12) {
            ThemeKicker(text: "World \((progress.order.firstIndex(of: w) ?? w) + 1) · Picture \(i + 1)", theme: theme)
            ThemeHeading(text: "Locked", theme: theme, size: 28)
            Text(why).font(theme.bodyFont(size: 16)).foregroundStyle(theme.fg)
            Spacer(minLength: 0)
            ThemeButton(title: "OK", theme: theme) { dismiss() }
        }
        .padding(24)
        .presentationBackground(theme.page.color)
    }
}

/// Where a level zooms out of. Square frames clip the zoom to their edge. Round (bonus) frames keep the default:
/// a 999-pt radius meant to make a circle made those frames draw nothing at all, so the zoom starts square there.
private struct ZoomSource: ViewModifier {
    let n: Int, zoom: Namespace.ID, round: Bool
    func body(content: Content) -> some View {
        if round { content.matchedTransitionSource(id: n, in: zoom) }
        else { content.matchedTransitionSource(id: n, in: zoom) { $0.clipShape(RoundedRectangle(cornerRadius: 1)) } }
    }
}
