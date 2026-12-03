import SandfallKit
import SwiftUI

/// The title (the web's `openTitle`): the last-played world's poster fills the screen above the words, then the
/// game's name in that world's display type, the tagline, the world and its movement, the progress shelf, and
/// Continue / Worlds.
struct TitleScreen: View {
    let app: AppModel
    @Environment(\.displayScale) private var scale
    @State private var wordsH: Double = 360
    @Environment(\.dynamicTypeSize) private var dynamicType

    static var subtitle: String { "\(Game.levelCount.formatted()) pictures in sand, \(Game.worldCount) worlds" }

    var body: some View {
        let w = app.lastWorld, theme = GameData.shared.themes[w], p = app.progress
        let started = p.totals.pictures > 0
        GeometryReader { geo in
            let wide = geo.size.width > 600
            let colW = min(geo.size.width, wide ? 520 : 600)
            // the poster takes whatever the words leave, at least a third of the screen; with very large text the
            // whole screen scrolls instead of squeezing anything
            let top = geo.safeAreaInsets.top
            let posterH = max(geo.size.height * 0.33, geo.size.height - wordsH)
            ScrollView {
                VStack(spacing: 0) {
                    Group {
                        if let img = Thumbs.poster(world: w, width: geo.size.width, height: posterH + top, scale: scale) {
                            img.resizable()
                        } else { Color.clear }
                    }
                    .frame(width: geo.size.width, height: posterH + top)
                    .padding(.top, -top)
                    .accessibilityHidden(true)
                    words(theme: theme, progress: p, started: started, width: geo.size.width)
                        .frame(maxWidth: colW, alignment: .leading)
                        .padding(.horizontal, wide ? 0 : 30)
                        .padding(.bottom, 18)
                        .onGeometryChange(for: Double.self) { $0.size.height } action: { wordsH = $0 }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .background(theme.page.color.ignoresSafeArea())
        }
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(theme.colorScheme)
    }

    @ViewBuilder
    private func words(theme: WorldTheme, progress p: GameProgress, started: Bool, width: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            let logo = WorldStyles.shared.style("logo", world: theme.world, width: width)
            let sz = logo?.1 ?? 76, lh = logo.map { $0.0.lineHeight / max(1, $0.0.size) } ?? 0.84
            VStack(alignment: .leading, spacing: sz * (lh - 1.17)) {
                StyledText(text: "Sand", part: "logo", theme: theme, width: width, relativeTo: .largeTitle)
                    .lineLimit(1).minimumScaleFactor(0.4)
                StyledText(text: "fall", part: "logo", theme: theme, width: width, relativeTo: .largeTitle)
                    .lineLimit(1).minimumScaleFactor(0.4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sandfall")
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("title")
            Rectangle().fill(theme.fg).frame(height: 3).padding(.top, 10).accessibilityHidden(true)
            StyledText(text: "Drain the picture.\nFill the jars.", part: "tag", theme: theme, width: width, relativeTo: .footnote)
                .padding(.top, 16)
            StyledText(text: "\(theme.name) · \(theme.movement)", part: "movement", theme: theme, width: width, relativeTo: .body)
                .padding(.top, 14)
            ProgressShelf(progress: p, theme: theme).padding(.top, 22)
            Text("\(p.totals.pictures.formatted()) of \(Game.levelCount.formatted()) pictures · \(p.totals.worlds) of \(Game.worldCount) worlds finished")
                .font(theme.bodyFont(size: 13, relativeTo: .footnote))
                .foregroundStyle(theme.muted)
                .padding(.top, 8)
            let layout = dynamicType.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                ThemeButton(title: started ? "Continue" : "Play", theme: theme, primary: true) { app.continueGame() }
                    .accessibilityIdentifier("play")
                ThemeButton(title: "Worlds", theme: theme) { app.openWorlds() }
                    .frame(maxWidth: dynamicType.isAccessibilitySize ? .infinity : 150)
                    .accessibilityIdentifier("worlds")
            }
            .padding(.top, 22)
        }
    }
}
