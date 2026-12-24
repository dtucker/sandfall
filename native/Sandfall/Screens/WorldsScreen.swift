import SandfallKit
import SwiftUI

/// The Gallery (N24): every room from the start, each with the paintings finished in it so far (empty dashed frames
/// for the rest, never "?"), how much is done, and a heart; the favourite room always has a painting in the choice of
/// what's next. Up top, the way to that choice. Tapping a room opens its wall.
struct WorldsScreen: View {
    let app: AppModel
    @State private var favorite: Int?
    @Environment(\.dynamicTypeSize) private var dynamicType

    var body: some View {
        let p = app.progress, theme = app.menuTheme, got = p.collected
        GeometryReader { geo in
            let cols = dynamicType.isAccessibilitySize ? 1 : geo.size.width > 900 ? 4 : geo.size.width > 600 ? 3 : 2
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScreenTitle(theme: theme, kicker: "The Gallery",
                                title: "\(got.pictures.formatted()) of \(Game.levelCount.formatted()) paintings",
                                sub: "\(Game.worldCount) rooms. Heart one to see more of it in your choices.", back: { app.path = [] })
                    ProgressShelf(progress: p, theme: theme).padding(.bottom, 4)
                    ThemeButton(title: p.inGuidedStart ? "Play" : "What's next?", theme: theme, primary: true) { app.continueGame() }
                        .accessibilityIdentifier("whats-next")
                        .padding(.bottom, 6)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: cols), spacing: 12) {
                        ForEach(0..<Game.worldCount, id: \.self) { w in
                            RoomCard(world: w, progress: p, page: theme, favorite: favorite == w,
                                     open: { app.openGallery(w) }, heart: { toggle(w) })
                        }
                    }
                }
                .frame(maxWidth: 900)
                .padding(.horizontal, 18).padding(.bottom, 30)
                .frame(maxWidth: .infinity)
            }
        }
        .background(theme.page.color.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
        .onAppear { favorite = app.progress.favorite }
    }

    private func toggle(_ w: Int) {
        let on = favorite != w
        Haptics.shared.play(on ? .light : .tick)
        withAnimation(.snappy) { favorite = on ? w : nil }
        SaveStore.shared.update { $0.setFavorite(on ? w : nil); $0.markSeen("favNote") }
    }
}

/// A room in the Gallery: six frames (its finished paintings in sand, in order; dashed frames for the rest), its name
/// in its own display type, how much is done, and its heart.
struct RoomCard: View {
    let world: Int, progress: GameProgress, page: WorldTheme
    let favorite: Bool
    let open: () -> Void, heart: () -> Void

    var body: some View {
        let t = GameData.shared.themes[world], size = Game.size(of: world)
        let done = Game.levels(inWorld: world).filter(progress.isDone)
        let shown = Array(done.prefix(6))
        ZStack(alignment: .bottomTrailing) {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 7) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                        ForEach(0..<6, id: \.self) { k in
                            if k < shown.count {
                                Color.clear.aspectRatio(1, contentMode: .fit)
                                    .overlay(Thumbs.image(shown[k]).resizable().interpolation(.none).scaledToFill())
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                            } else {
                                RoundedRectangle(cornerRadius: 3)
                                    .strokeBorder(page.fg.opacity(0.22), style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                                    .aspectRatio(1, contentMode: .fit)
                            }
                        }
                    }
                    Text(t.headingUppercase ? t.name.uppercased() : t.name)
                        .font(t.font("display", weight: t.headingWeight, size: 16, relativeTo: .headline))
                        .foregroundStyle(page.fg)
                        .lineLimit(2).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(done.count == size ? "Finished · \(size)" : "\(done.count) of \(size) · \(100 * done.count / size)%")
                        .font(page.label(size: 11, relativeTo: .caption2)).monospacedDigit()
                        .foregroundStyle(page.muted)
                        .padding(.trailing, 28)
                }
                .padding(9)
                .background(RoundedRectangle(cornerRadius: 12).fill(page.surface))
                .shadow(color: .black.opacity(0.1), radius: 6, y: 3)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(t.name), \(t.movement). \(done.count) of \(size) done\(favorite ? ", your favourite room" : "")")
            .accessibilityIdentifier("world-\(world)")
            Button(action: heart) {
                Image(systemName: favorite ? "heart.fill" : "heart")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(favorite ? Color(red: 0.76, green: 0.27, blue: 0.25) : page.muted.opacity(0.6))
                    .frame(width: 40, height: 40).contentShape(Rectangle())
            }
            .accessibilityLabel(favorite ? "\(t.name) is your favourite room" : "Make \(t.name) your favourite room")
            .accessibilityIdentifier("heart-\(world)")
        }
    }
}

/// A world as a gallery postcard: one of its paintings behind a white mat, a postage stamp with its years, its name
/// in its own display type, its movement and size.
struct Postcard: View {
    let world: Int
    var body: some View {
        let t = GameData.shared.themes[world]
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                if let img = WorldArt.picture(world) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(maxWidth: .infinity).frame(height: 178).clipped()
                }
                // the stamp
                Text(t.years)
                    .font(t.label(size: 10)).tracking(t.tracking("l-track", size: 10))
                    .foregroundStyle(t.onAccent)
                    .padding(.horizontal, 8).padding(.vertical, 6)
                    .background(Rectangle().fill(t.signature))
                    .overlay(Rectangle().strokeBorder(t.onAccent.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [2.5, 2.5])).padding(3))
                    .rotationEffect(.degrees(6))
                    .padding(10)
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            }
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t.headingUppercase ? t.name.uppercased() : t.name)
                        .font(t.font("display", weight: t.headingWeight, size: 22, relativeTo: .headline))
                        .tracking(t.tracking("h-track", size: 22))
                        .lineLimit(2).minimumScaleFactor(0.7)
                    Text(t.movement.uppercased())
                        .font(t.label(size: 10)).tracking(t.tracking("l-track", size: 10))
                        .foregroundStyle(t.accent)
                    Text("\(Game.size(of: world)) pictures")
                        .font(t.bodyFont(size: 13, relativeTo: .footnote)).foregroundStyle(t.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.headline.weight(.bold)).foregroundStyle(t.onAccent)
                    .frame(width: 40, height: 40).background(Circle().fill(t.signature))
            }
            .foregroundStyle(t.fg)
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(t.page.color)
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.99, green: 0.98, blue: 0.96)))
        .shadow(color: .black.opacity(0.16), radius: 12, y: 7)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .accessibilityElement(children: .combine)
    }
}

/// Small pictures of a world for menus: its first (and easiest) painting, decoded once.
@MainActor
enum WorldArt {
    private static var cache: [Int: UIImage] = [:]
    static func picture(_ world: Int) -> UIImage? {
        if let c = cache[world] { return c }
        guard world >= 0, world < Game.worldCount, let img = ArtworkReveal.image(Game.start(of: world)) else { return nil }
        cache[world] = img
        return img
    }
}

/// The top of the worlds list and the picker: back, a kicker, the heading, one line under it.
struct ScreenTitle: View {
    let theme: WorldTheme, kicker: String, title: String, sub: String
    let back: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button(action: back) { Image(systemName: "chevron.left").font(.title3.weight(.semibold)) }
                .accessibilityLabel("Back")
                .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                .tint(theme.fg)
                .padding(.bottom, 10)
            ThemeKicker(text: kicker, theme: theme)
            ThemeHeading(text: title, theme: theme, size: 34).accessibilityAddTraits(.isHeader)
            Text(sub).font(theme.bodyFont(size: 15)).foregroundStyle(theme.muted)
        }
        .padding(.top, 8).padding(.bottom, 10)
    }
}

/// A world as a card: its number, its name in its own display type, its movement, and how much of it is done.
/// `progress` nil: a world on offer (not found yet).
struct WorldCard: View {
    let world: Int, number: String
    let progress: GameProgress?
    let page: WorldTheme

    var body: some View {
        let t = GameData.shared.themes[world]
        let done = progress?.doneCount(inWorld: world) ?? 0
        let finished = progress?.isWorldDone(world) ?? false
        HStack(spacing: 14) {
            // one of the world's paintings, with its number on a little tag (N21: no "?" boxes)
            ZStack(alignment: .bottomLeading) {
                if let img = WorldArt.picture(world) {
                    Image(uiImage: img).resizable().scaledToFill().frame(width: 60, height: 60).clipped()
                } else { t.signature }
                Text(number)
                    .font(t.font("display", weight: t.headingWeight, size: 13, relativeTo: .footnote)).monospacedDigit()
                    .foregroundStyle(t.onAccent)
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(Rectangle().fill(t.signature))
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.9)))
            .shadow(color: .black.opacity(0.15), radius: 3, y: 2)
            .rotationEffect(.degrees(world % 2 == 0 ? -2 : 2))
            VStack(alignment: .leading, spacing: 3) {
                Text(t.headingUppercase ? t.name.uppercased() : t.name)
                    .font(t.font("display", weight: t.headingWeight, size: 21, relativeTo: .headline))
                    .tracking(t.tracking("h-track", size: 21))
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(t.movement.uppercased())
                    .font(t.label(size: 10)).tracking(t.tracking("l-track", size: 10))
                    .foregroundStyle(t.accent)
                Text(progress == nil ? "\(Game.size(of: world)) pictures"
                     : finished ? "Finished · \(done) of \(Game.size(of: world)) done"
                     : done > 0 ? "\(done) of \(Game.size(of: world)) done" : "\(Game.size(of: world)) pictures")
                    .font(t.bodyFont(size: 13, relativeTo: .footnote)).foregroundStyle(t.muted)
                if progress != nil {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.fg.opacity(0.12))
                            Capsule().fill(t.signature).frame(width: g.size.width * Double(done) / Double(Game.size(of: world)))
                        }
                    }
                    .frame(height: 3).padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(t.muted)
        }
        .foregroundStyle(t.fg)
        .padding(14)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // each world's card in its own colours, so the list previews the worlds
        .background(RoundedRectangle(cornerRadius: min(t.radius("radius"), 20)).fill(t.page.color))
        .overlay(RoundedRectangle(cornerRadius: min(t.radius("radius"), 20)).stroke(page.fg.opacity(0.12), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
