import QuartzCore
import SandfallKit
import SwiftUI

/// A level's board: the Metal sand in its well, with the vector chrome under and over it, laid out by
/// `BoardLayout` exactly as the web version lays it out. Sits at the bottom of the room it's given, centred.
/// The Metal view's display link runs the clock (`BoardMotion`); the chrome redraws every display frame.
struct BoardView: View {
    let motion: BoardMotion
    var still = false

    var body: some View {
        GeometryReader { geo in
            let L = motion.scene.layout(width: geo.size.width, height: geo.size.height)
            let _ = motion.use(L)
            let chrome = BoardChrome(scene: motion.scene, L: L, motion: motion)
            ZStack(alignment: .topLeading) {
                Canvas { g, _ in chrome.under(&g) }
                SandView(motion: motion, side: L.P, still: still)
                    .frame(width: L.P, height: L.P)
                    .offset(x: L.picX, y: L.picY)
                TimelineView(.animation(paused: still)) { tl in
                    // reading the timeline's date inside the renderer makes SwiftUI redraw the canvas every frame
                    Canvas { g, _ in
                        _ = tl.date
                        let t0 = CACurrentMediaTime()
                        chrome.over(&g)
                        motion.stats.addDraw(CACurrentMediaTime() - t0)
                    }
                }
                .allowsHitTesting(false)
            }
            .frame(width: L.W, height: L.H, alignment: .topLeading)
            .contentShape(Rectangle())
            .gesture(BoardTouch.gesture(motion), including: still ? .none : .all)
            .position(x: geo.size.width / 2, y: geo.size.height - L.H / 2)
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("board")
            .accessibilityLabel("Level board")
        }
    }
}

/// Test screen: one level's board on its world's page colour, with room left at the top for the header N9 adds.
/// Launch arguments: `-board <level>` opens it; `-autoplay` plays it by the golden bot's moves; `-still` draws
/// the start once and stops; `-overlay` (debug builds) shows frame times.
struct BoardPreviewScreen: View {
    @State private var motion: BoardMotion
    @Environment(\.scenePhase) private var phase
    let still: Bool, overlay: Bool
    init(level: Int, autoplay: Bool, still: Bool, overlay: Bool) {
        _motion = State(initialValue: BoardMotion(scene: BoardScene(level: level), autoplay: autoplay))
        self.still = still; self.overlay = overlay
    }
    /// The header N9 puts above the board (the web's HUD row), kept clear so layouts match the web's.
    static let headerHeight = 62.0

    var body: some View {
        ZStack(alignment: .top) {
            motion.scene.theme.page.color.ignoresSafeArea()
            BoardView(motion: motion, still: still)
                .padding(.top, Self.headerHeight)
            #if DEBUG
            if overlay { FrameOverlay(stats: motion.stats) }
            #endif
        }
        .onChange(of: phase) { _, p in if p != .active { motion.quiet() } }
    }
}

/// One finger on the board: down (the first change), moves, up. Positions are in the board's own points.
@MainActor
protocol TouchTarget: AnyObject, Sendable {
    var touching: Bool { get set }
    func touchDown(_ p: CGPoint)
    func touchMoved(_ p: CGPoint)
    func touchUp()
}

enum BoardTouch {
    @MainActor static func gesture(_ t: TouchTarget) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                MainActor.assumeIsolated {
                    if !t.touching { t.touching = true; t.touchDown(v.startLocation) }
                    t.touchMoved(v.location)
                }
            }
            .onEnded { _ in MainActor.assumeIsolated { t.touching = false; t.touchUp() } }
    }
}

#if DEBUG
/// Frame times over the last second: frames per second, the slowest frame, and frames that missed their slot.
struct FrameOverlay: View {
    let stats: FrameStats
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let s = stats
            Text(String(format: "%.0f fps · worst %.1f ms · missed %d (total %d) · game %.1f ms · draw %.1f ms", s.fps, s.worstMs, s.dropped, s.totalDropped, s.gameMs, s.drawMs))
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(.black.opacity(0.7), in: .capsule)
                .padding(.top, 8)
                .accessibilityIdentifier("frameStats")
        }
    }
}
#endif
