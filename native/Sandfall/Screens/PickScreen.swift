import SandfallKit
import SwiftUI

/// What's next? (N24, Dan 2026-12-23: "every level you can pick what's next... show easiest at the top and hardest at
/// the bottom"): three paintings, each the next one of a different room, dealt in as postcards, gentlest first; no
/// difficulty words. The favourite room (♥) always has one. Tapping a card lifts it while the others fly off, then it
/// opens. Each card has its own heart, so a room can be made the favourite right here; the first time, a note says
/// what that does.
struct PickScreen: View {
    let app: AppModel
    /// The level just finished (nil: opened from a menu).
    let after: Int?
    @State private var picks: [Int] = []
    @State private var dealt = 0
    @State private var picked: Int?
    @State private var favorite: Int?
    @State private var tip = false
    /// How many times the choice has been shown before this one (N24b, Dan 2026-12-25: the explanations only for the
    /// first few times, then a simpler page).
    @State private var views = 0
    static let explainFor = 3

    var body: some View {
        let theme = app.menuTheme
        let p = app.progress
        let justGuided = after.map { GameProgress.guided.last == $0 } ?? false
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button { app.closeChoice() } label: { Image(systemName: "square.grid.2x2").font(.title3.weight(.semibold)) }
                        .accessibilityLabel("Gallery")
                        .accessibilityIdentifier("pick-gallery")
                        .buttonStyle(.glass).buttonBorderShape(.circle).controlSize(.large)
                        .tint(theme.fg)
                    Spacer()
                }
                .padding(.bottom, 6)
                ThemeKicker(text: after.map { "You finished · \(GameData.shared.level($0).name)" } ?? "Jar Nouveau", theme: theme)
                    .lineLimit(1)
                ThemeHeading(text: "What's next?", theme: theme, size: 34).accessibilityAddTraits(.isHeader)
                if justGuided || views < Self.explainFor || picks.count == 1 {
                    Text(justGuided ? "From here on, you choose. Gentlest at the top, trickiest at the bottom."
                         : picks.count > 1 ? "Gentlest at the top, trickiest at the bottom." : "One painting left to find.")
                        .font(theme.bodyFont(size: 15)).foregroundStyle(theme.muted)
                        .padding(.bottom, 4)
                }
                VStack(spacing: 16) {
                    ForEach(Array(picks.enumerated()), id: \.element) { k, n in
                        let w = Game.place(of: n).world
                        let gone = picked != nil && picked != n, chosen = picked == n
                        PickCard(n: n, page: theme, progress: p, favorite: favorite == w,
                                 heart: { toggleFavorite(w) }, pick: { pick(n) })
                            .disabled(picked != nil)
                            .rotationEffect(.degrees(chosen ? 0 : [-1.2, 0.9, -0.6][k % 3]))
                            // dealt in from above, one after another; then the pick lifts and the rest fly off
                            .offset(x: gone ? (k % 2 == 0 ? -700 : 700) : 0, y: k < dealt ? 0 : -900)
                            .rotationEffect(.degrees(gone ? (k % 2 == 0 ? -20 : 20) : (k < dealt ? 0 : -10)))
                            .scaleEffect(chosen ? 1.04 : 1)
                            .opacity(gone ? 0 : 1)
                            .zIndex(chosen ? 1 : 0)
                    }
                }
                if tip && picked == nil {
                    FavoriteNote(theme: theme) { withAnimation(.snappy) { tip = false }; SaveStore.shared.update { $0.markSeen("favNote") } }
                        .padding(.top, 8)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 40)
            .frame(maxWidth: .infinity)
        }
        .background(theme.page.color.ignoresSafeArea())
        .preferredColorScheme(theme.colorScheme)
        .onAppear {
            var o: [Int] = []
            SaveStore.shared.update { o = $0.picks() }
            picks = o
            favorite = app.progress.favorite
            views = Int(app.progress.save["sandfall-pickViews"] ?? "") ?? 0
            SaveStore.shared.update { $0.setValue("pickViews", String(views + 1)) }
            tip = app.progress.favorite == nil && !app.progress.hasSeen("favNote") && !app.progress.inGuidedStart
                && views < Self.explainFor
            for k in o.indices {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12 + Double(k) * 0.14) {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.66)) { dealt = k + 1 }
                    Haptics.shared.play(.tick)
                }
            }
        }
    }

    private func toggleFavorite(_ w: Int) {
        let on = favorite != w
        Haptics.shared.play(on ? .light : .tick)
        withAnimation(.snappy) { favorite = on ? w : nil; tip = false }
        var o: [Int] = []
        SaveStore.shared.update { $0.setFavorite(on ? w : nil); $0.markSeen("favNote"); o = $0.picks() }
        // dealt again around the new favourite: its painting comes in, in its place by gentleness
        if o != picks { withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { picks = o; dealt = o.count } }
    }

    private func pick(_ n: Int) {
        Haptics.shared.play(.success)
        Sound.shared.star(2)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.58)) { picked = n }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { app.choose(level: n) }
    }
}

/// One painting on offer: the painting itself, its room (in that room's accent), its title and artist, how much of
/// the room is done, and a heart for the room.
struct PickCard: View {
    let n: Int, page: WorldTheme, progress: GameProgress
    let favorite: Bool
    let heart: () -> Void, pick: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicType

    var body: some View {
        let w = Game.place(of: n).world, room = GameData.shared.themes[w]
        let credit = ArtworkReveal.raw(n), done = progress.doneCount(inWorld: w), size = Game.size(of: w)
        let title = GameData.shared.level(n).name
        let by = [credit?.artist, credit?.date.map(Self.year)].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        let side = dynamicType.isAccessibilitySize ? 110.0 : 150.0
        ZStack(alignment: .topTrailing) {
            Button(action: pick) {
                HStack(spacing: 0) {
                    PaintingThumb(n: n).frame(width: side, height: side).clipped()
                    VStack(alignment: .leading, spacing: 4) {
                        Text(room.name.uppercased())
                            .font(page.label(size: 10)).tracking(1.6)
                            .foregroundStyle(room.signature)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.trailing, 30)
                        Text(title)
                            .font(page.font("display", weight: page.headingWeight, size: 20, relativeTo: .headline))
                            .foregroundStyle(page.fg)
                            .lineLimit(3).minimumScaleFactor(0.7)
                        if !by.isEmpty {
                            Text(by).font(page.bodyFont(size: 13, relativeTo: .footnote)).foregroundStyle(page.muted).lineLimit(2)
                        }
                        Spacer(minLength: 4)
                        Text(done == 0 ? "New room · \(size) paintings" : "\(done) of \(size) in this room")
                            .font(page.label(size: 11, relativeTo: .caption2)).foregroundStyle(page.muted)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(page.fg.opacity(0.1))
                                Capsule().fill(room.signature).frame(width: max(3, g.size.width * Double(done) / Double(size)))
                            }
                        }
                        .frame(height: 4)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: side)
                .background(RoundedRectangle(cornerRadius: 14).fill(page.surface))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(color: .black.opacity(0.13), radius: 9, y: 5)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("\(title), \(room.name)\(by.isEmpty ? "" : ", " + by). \(done) of \(size) in this room done.")
            .accessibilityIdentifier("pick-\(n)")
            Button(action: heart) {
                Image(systemName: favorite ? "heart.fill" : "heart")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(favorite ? Color(red: 0.76, green: 0.27, blue: 0.25) : page.muted.opacity(0.7))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(favorite ? "\(room.name) is your favourite room" : "Make \(room.name) your favourite room")
            .accessibilityAddTraits(favorite ? .isSelected : [])
            .accessibilityIdentifier("heart-\(w)")
        }
    }

    /// "1938-01-01" → "1938"; anything else as it is.
    static func year(_ d: String) -> String {
        if d.count == 10, d.dropFirst(4).first == "-", let y = Int(d.prefix(4)) { return String(y) }
        return d
    }
}

/// A painting (its museum image), made smaller once and kept.
struct PaintingThumb: View {
    let n: Int
    var body: some View {
        if let img = PaintingThumb.image(n) {
            Image(uiImage: img).resizable().scaledToFill()
        } else {
            Thumbs.image(n).resizable().interpolation(.none).scaledToFill()
        }
    }
    @MainActor private static var cache: [Int: UIImage] = [:]
    @MainActor static func image(_ n: Int) -> UIImage? {
        if let i = cache[n] { return i }
        guard let full = ArtworkReveal.image(n) else { return nil }
        let side = 360.0, s = min(full.size.width, full.size.height)
        let k = side / max(1, s)
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        let img = UIGraphicsImageRenderer(size: CGSize(width: full.size.width * k, height: full.size.height * k), format: fmt).image { _ in
            full.draw(in: CGRect(x: 0, y: 0, width: full.size.width * k, height: full.size.height * k))
        }
        cache[n] = img
        return img
    }
}

/// The first few times the choice shows with no favourite room: what hearting a room does (a light outlined note).
struct FavoriteNote: View {
    let theme: WorldTheme
    let done: () -> Void
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "heart.fill").foregroundStyle(Color(red: 0.76, green: 0.27, blue: 0.25)).padding(.top, 2)
            VStack(alignment: .leading, spacing: 8) {
                (Text("Have a favourite room? ").bold() + Text("Tap the heart on a painting, or on a room in the Gallery, and one of that room's paintings will always be among your choices."))
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Got it", action: done).font(.callout.weight(.semibold))
                    .accessibilityIdentifier("fav-note-ok")
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(theme.fg)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.fg.opacity(0.18), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("fav-note")
    }
}
