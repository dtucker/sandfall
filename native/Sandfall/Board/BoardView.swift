import SandfallKit
import SwiftUI

/// A level's board: the Metal sand in its well, with the vector chrome under and over it, laid out by
/// `BoardLayout` exactly as the web version lays it out. Sits at the bottom of the room it's given, centred.
struct BoardView: View {
    let scene: BoardScene

    var body: some View {
        GeometryReader { geo in
            let L = scene.layout(width: geo.size.width, height: geo.size.height)
            let chrome = BoardChrome(scene: scene, L: L)
            ZStack(alignment: .topLeading) {
                Canvas { g, _ in chrome.under(&g) }
                SandView(scene: scene, side: L.P)
                    .frame(width: L.P, height: L.P)
                    .offset(x: L.picX, y: L.picY)
                Canvas { g, _ in chrome.over(&g) }
                    .allowsHitTesting(false)
            }
            .frame(width: L.W, height: L.H, alignment: .topLeading)
            .position(x: geo.size.width / 2, y: geo.size.height - L.H / 2)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("board")
            .accessibilityLabel("Level board")
        }
    }
}

/// N6 test screen: one level's board on its world's page colour, with room left at the top for the header N9
/// adds. Opened with the launch argument `-board <level>` (UI tests use it for screenshots).
struct BoardPreviewScreen: View {
    let scene: BoardScene
    /// The header N9 puts above the board (the web's HUD row), kept clear so layouts match the web's.
    static let headerHeight = 62.0

    var body: some View {
        ZStack {
            scene.theme.page.color.ignoresSafeArea()
            BoardView(scene: scene)
                .padding(.top, Self.headerHeight)
        }
    }
}
