import QuartzCore
import SandfallKit
import SwiftUI

/// A level's board: the Metal sand in its well, with the vector chrome under and over it, laid out by
/// `BoardLayout` exactly as the web version lays it out. Sits at the bottom of the room it's given, centred.
/// The Metal view's display link runs the clock (`BoardMotion`); the chrome redraws every display frame.
struct BoardView: View {
    let motion: BoardMotion
    var still = false
    /// The plaque and the artwork first (M8, N20): owned by the level screen, drawn here over the picture.
    var intro: Intro? = nil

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
                        chrome.over(&g, enter: intro?.reveal, now: tl.date)
                        motion.stats.addDraw(CACurrentMediaTime() - t0)
                    }
                }
                .allowsHitTesting(false)
                if let r = intro?.reveal, intro?.active == true {
                    // the painting over the sand, and its plaque where the jars will be (N20d)
                    TimelineView(.animation(paused: still)) { tl in
                        Canvas { g, _ in
                            r.draw(&g, pic: CGRect(x: L.picX, y: L.picY, width: L.P, height: L.P),
                                   below: CGRect(x: 0, y: L.drainY + 4, width: L.W, height: max(60, L.H - L.drainY - 4)),
                                   theme: motion.scene.theme, now: tl.date)
                        }
                    }
                    // where the canvas is on screen: the full-screen catcher's swipe is mapped onto the plaque (N23)
                    .onGeometryChange(for: CGPoint.self) { $0.frame(in: .global).origin } action: { r.origin = $0 }
                    .allowsHitTesting(false)
                }
            }
            .frame(width: L.W, height: L.H, alignment: .topLeading)
            .contentShape(Rectangle())
            .gesture(BoardTouch.gesture(motion), including: still ? .none : .all)
            .onAppear { intro?.start(level: motion.board.level.n, still: still) }
            .onChange(of: motion.status.moved) { _, m in if m { ArtworkReveal.seen.insert(motion.board.level.n) } }
            // a trackpad or mouse pointer outlines what a click would move (N15)
            .onContinuousHover(coordinateSpace: .local) { phase in
                switch phase {
                case .active(let p): motion.hover(at: p)
                case .ended: motion.hover(at: nil)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("board")
            .accessibilityLabel("Level board")
            .accessibilityHidden(A11y.shared.voiceOver)
            .overlay(alignment: .topLeading) {
                BoardAccessibility(motion: motion, L: L)
            }
            .position(x: geo.size.width / 2, y: geo.size.height - L.H / 2)
        }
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
