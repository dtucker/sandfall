import SandfallKit
import SwiftUI

/// Every world found so far, in the order found (the web's "Your worlds"), with the progress shelf on top and, at
/// the end, the next world to find.
struct WorldsScreen: View {
    let app: AppModel

    var body: some View {
        let p = app.progress, theme = GameData.shared.themes[app.lastWorld]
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
                    let card = NextWorldCard(theme: theme, ready: owed,
                                             title: owed ? "Pick your next world" : "A new world",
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

/// Picking the next world: two or three worlds not seen yet; the others stay hidden.
struct ChooseScreen: View {
    let app: AppModel
    @State private var offer: [Int] = []

    var body: some View {
        let p = app.progress, theme = GameData.shared.themes[app.lastWorld]
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                ScreenTitle(theme: theme, kicker: "World \(p.order.count + 1)", title: "Pick a world",
                            sub: offer.isEmpty ? "Finish a world to pick the next one." : "Choose one. The others stay hidden for now.",
                            back: { app.path.removeLast() })
                ForEach(offer, id: \.self) { w in
                    Button {
                        Haptics.shared.play(.success)
                        Sound.shared.star(2)
                        app.choose(world: w)
                    } label: {
                        WorldCard(world: w, number: "?", progress: nil, page: theme)
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("Pick \(GameData.shared.themes[w].name), \(GameData.shared.themes[w].movement)")
                    .accessibilityIdentifier("offer-\(w)")
                }
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 18).padding(.bottom, 30)
            .frame(maxWidth: .infinity)
        }
        .background(theme.page.color.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
        .onAppear {
            var o: [Int] = []
            SaveStore.shared.update { o = $0.currentOffer() }
            offer = o
        }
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
            Text(number)
                .font(t.font("display", weight: t.headingWeight, size: 22, relativeTo: .title3)).monospacedDigit()
                .foregroundStyle(t.onAccent)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: min(t.radius("radius"), 14)).fill(t.signature))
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
    let theme: WorldTheme, ready: Bool, title: String, sub: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: ready ? "plus" : "questionmark").font(.title3.weight(.semibold))
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: min(theme.radius("radius"), 14)).fill(ready ? theme.onAccent.opacity(0.2) : theme.fg.opacity(0.07)))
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
