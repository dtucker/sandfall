import SandfallKit
import SwiftUI

/// Every world found so far, in the order found (the web's "Your worlds"), with the progress shelf on top and, at
/// the end, the next world to find.
struct WorldsScreen: View {
    let app: AppModel

    var body: some View {
        let p = app.progress, theme = app.menuTheme
        let left = p.lockedWorlds.count, owed = p.picksOwed > 0
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTitle(theme: theme, kicker: "Jar Nouveau", title: "Your worlds",
                            sub: "\(p.order.count) of \(Game.worldCount) worlds found", back: { app.path = [] })
                ProgressShelf(progress: p, theme: theme).padding(.bottom, 8)
                ForEach(Array(p.order.enumerated()), id: \.element) { k, w in
                    Button { app.openGallery(w) } label: {
                        WorldCard(world: w, number: String(format: "%02d", k + 1), progress: p, page: theme)
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityIdentifier("world-\(w)")
                }
                if left > 0 {
                    let card = NextWorldCard(theme: theme, ready: owed, peeks: Array(p.lockedWorlds.prefix(3)),
                                             title: owed ? "Pick your next world" : "More worlds to find",
                                             sub: owed ? "Choose from \(min(3, left)) worlds you haven't seen"
                                                 : "Finish a world to pick the next one · \(left) left to find")
                    if owed { Button { app.openChoose() } label: { card }.buttonStyle(PressStyle()) } else { card }
                }
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 18).padding(.bottom, 30)
            .frame(maxWidth: .infinity)
        }
        .background(theme.page.color.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
    }
}

/// Picking the next world (N21, Dan 2026-12-22: "this page sucks... no ? marks, add whimsy"): the offered worlds are
/// dealt in as gallery postcards, each with a real painting from that world, tilted and gently swaying. Picking one
/// lifts it with a wiggle while the others fly off, then the world opens.
struct ChooseScreen: View {
    let app: AppModel
    @State private var offer: [Int] = []
    @State private var dealt = 0
    @State private var picked: Int?

    var body: some View {
        let p = app.progress, theme = app.menuTheme
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTitle(theme: theme, kicker: "World \(p.order.count + 1)", title: "Where to next?",
                            sub: offer.isEmpty ? "Finish a world to pick the next one."
                                : "\(offer.count == 3 ? "Three" : "Two") galleries just opened. Pick one; the others wait for later.",
                            back: { app.path.removeLast() })
                VStack(spacing: 26) {
                    ForEach(Array(offer.enumerated()), id: \.element) { k, w in
                        let gone = picked != nil && picked != w, chosen = picked == w
                        Button { pick(w) } label: {
                            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: picked != nil)) { tl in
                                let t = tl.date.timeIntervalSinceReferenceDate
                                // each card leans its own way and sways a little, out of step with the others
                                let lean = [-2.2, 1.6, -1.1][k % 3] + 0.9 * sin(t * 1.1 + Double(k) * 2.1)
                                Postcard(world: w).rotationEffect(.degrees(chosen ? 0 : lean))
                            }
                        }
                        .buttonStyle(PressStyle())
                        .disabled(picked != nil)
                        // dealt in from above, one after another; then the pick lifts and the rest fly off
                        .offset(x: gone ? (k % 2 == 0 ? -700 : 700) : 0, y: k < dealt ? 0 : -900)
                        .rotationEffect(.degrees(gone ? (k % 2 == 0 ? -25 : 25) : (k < dealt ? 0 : -14)))
                        .scaleEffect(chosen ? 1.06 : 1)
                        .opacity(gone ? 0 : 1)
                        .zIndex(chosen ? 1 : 0)
                        .accessibilityLabel("Pick \(GameData.shared.themes[w].name), \(GameData.shared.themes[w].movement)")
                        .accessibilityIdentifier("offer-\(w)")
                    }
                }
                .padding(.top, 6)
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 22).padding(.bottom, 40)
            .frame(maxWidth: .infinity)
        }
        .background(theme.page.color.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
        .onAppear {
            var o: [Int] = []
            SaveStore.shared.update { o = $0.currentOffer() }
            offer = o
            for k in o.indices {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15 + Double(k) * 0.16) {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { dealt = k + 1 }
                    Haptics.shared.play(.tick)
                }
            }
        }
    }

    private func pick(_ w: Int) {
        Haptics.shared.play(.success)
        Sound.shared.star(2)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { picked = w }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { app.choose(world: w) }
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

struct NextWorldCard: View {
    let theme: WorldTheme, ready: Bool
    /// Worlds still to find, peeked at blurred (up to three).
    var peeks: [Int] = []
    let title: String, sub: String
    var body: some View {
        HStack(spacing: 14) {
            // a little fan of face-down postcards: blurred peeks at worlds still to find (N21: no "?")
            ZStack {
                ForEach(Array(peeks.enumerated()), id: \.offset) { k, w in
                    Group {
                        if let img = WorldArt.picture(w) { Image(uiImage: img).resizable().scaledToFill() } else { theme.fg.opacity(0.2) }
                    }
                    .frame(width: 40, height: 50).clipped()
                    .blur(radius: 3.5)
                    .padding(2).background(Color.white.opacity(0.92))
                    .rotationEffect(.degrees(Double(k - 1) * 13), anchor: .bottom)
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                }
                Image(systemName: "sparkles").font(.callout.weight(.bold))
                    .foregroundStyle(ready ? theme.onAccent : theme.accent)
                    .offset(x: 18, y: -20)
            }
            .frame(width: 62, height: 60)
            VStack(alignment: .leading, spacing: 3) {
                Text(theme.headingUppercase ? title.uppercased() : title)
                    .font(theme.font("display", weight: theme.headingWeight, size: 20, relativeTo: .headline))
                Text(sub).font(theme.bodyFont(size: 13, relativeTo: .footnote)).opacity(0.85)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(ready ? theme.onAccent : theme.fg)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: min(theme.radius("radius"), 20))
            .fill(ready ? theme.accent : theme.fg.opacity(0.05)))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(ready ? "pick-world" : "new-world")
    }
}
