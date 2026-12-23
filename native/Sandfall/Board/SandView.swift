import MetalKit
import SwiftUI

/// The picture well in Metal: the sand, one texel per grain, scaled up crisp over the striped empty well, and the
/// finished picture fading back in. Its display link (120 Hz where the screen allows) is the board's clock: each
/// frame advances `BoardMotion`, which steps the game at a fixed 60 Hz and animates everything else per frame.
/// What the Metal well draws: a grid of RGBA sand (one pixel per grain, clear where the well shows) and a clock.
@MainActor
protocol SandSource: AnyObject {
    var gridSize: (w: Int, h: Int) { get }
    /// The sand now, and as the level started (for the finish's reveal).
    var pixels: [UInt8] { get }
    var startPixels: [UInt8] { get }
    /// Set when the sand changed since the Metal view last uploaded it; `repaint()` rebuilds `pixels`.
    var sandDirty: Bool { get set }
    func repaint()
    /// The empty well's stripes (cells left clear in `pixels`).
    var well: RGBA { get }
    var wellLine: RGBA { get }
    /// Seconds since the finished picture started coming back, if it has.
    var reveal: Double? { get }
    var stats: FrameStats { get }
    /// Hold to find (N23): the held jar's grain shades and how far the rest has dimmed (0...1); nil when none.
    var focus: (shades: [RGBA], amount: Double)? { get }
    func frame(dt: Double)
}

struct SandView: UIViewRepresentable {
    let motion: SandSource
    /// The picture's side in points.
    let side: Double
    /// Debug: draw once and stop (screenshots of the still board).
    var still = false

    func makeCoordinator() -> SandRenderer { SandRenderer() }

    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: context.coordinator.device)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.preferredFramesPerSecond = 120
        v.isPaused = still
        v.enableSetNeedsDisplay = still
        v.isOpaque = true
        v.delegate = context.coordinator
        v.accessibilityIdentifier = "sand"
        context.coordinator.attach(motion: motion, side: side)
        return v
    }

    func updateUIView(_ v: MTKView, context: Context) {
        context.coordinator.attach(motion: motion, side: side)
        if still { v.setNeedsDisplay() }
    }
}

/// The GPU objects every board shares, made once. The shader is compiled off the main thread (`warmUp()` at launch):
/// on a fresh install iOS compiles it from scratch, which froze the title and the first plaque for seconds
/// (Dan, 2026-12-21; 26 s on the CI simulator). The sand isn't drawn until it's ready; the plaque covers it anyway.
@MainActor
final class SandGPU {
    static let shared = SandGPU()
    let device = MTLCreateSystemDefaultDevice()!
    lazy var queue = device.makeCommandQueue()!
    private(set) var pipeline: MTLRenderPipelineState?
    private var started = false

    func warmUp() {
        guard !started else { return }
        started = true
        _ = queue
        let lib = device.makeDefaultLibrary()!
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = lib.makeFunction(name: "sandVertex")
        d.fragmentFunction = lib.makeFunction(name: "sandFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm
        #if DEBUG
        StallWatch.shared.mark("shader compile start")
        #endif
        device.makeRenderPipelineState(descriptor: d) { state, _ in
            nonisolated(unsafe) let ready = state
            DispatchQueue.main.async {
                SandGPU.shared.pipeline = ready
                #if DEBUG
                StallWatch.shared.mark("shader ready")
                #endif
            }
        }
    }
}

@MainActor
final class SandRenderer: NSObject, @preconcurrency MTKViewDelegate {
    let device = SandGPU.shared.device
    private var queue: MTLCommandQueue { SandGPU.shared.queue }
    private var texture: MTLTexture?, startTexture: MTLTexture?
    private weak var motion: SandSource?
    private var side = 1.0
    private var last: CFTimeInterval?

    /// Matches `WellUniforms` in Sand.metal.
    struct Uniforms {
        var well: SIMD4<Float>; var wellLine: SIMD4<Float>
        var side: Float; var scale: Float; var reveal: Float; var revealDY: Float; var sheenX: Float
        var focus0 = SIMD4<Float>(repeating: -1), focus1 = SIMD4<Float>(repeating: -1)
        var focus2 = SIMD4<Float>(repeating: -1), focus3 = SIMD4<Float>(repeating: -1)
        var focusAmt: Float = 0, glow: Float = 0
    }

    /// The colour-patterns setting the uploaded sand was painted with.
    private var patternsShown = Settings.patterns

    func attach(motion: SandSource, side: Double) {
        let fresh = self.motion !== motion
        self.motion = motion; self.side = side
        guard fresh else { return }
        let (W, H) = motion.gridSize
        func make() -> MTLTexture {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: W, height: H, mipmapped: false)
            d.usage = .shaderRead
            return device.makeTexture(descriptor: d)!
        }
        texture = make(); startTexture = make()
        upload(motion.startPixels, to: startTexture!, W, H)
        motion.sandDirty = true
        last = nil
    }

    private func upload(_ px: [UInt8], to t: MTLTexture, _ W: Int, _ H: Int) {
        px.withUnsafeBytes { b in t.replace(region: MTLRegionMake2D(0, 0, W, H), mipmapLevel: 0, withBytes: b.baseAddress!, bytesPerRow: W * 4) }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let motion, let texture else { return }
        let now = CACurrentMediaTime()
        if !view.isPaused {
            motion.stats.setTarget(fps: view.window?.screen.maximumFramesPerSecond ?? 60)
            motion.frame(dt: last.map { now - $0 } ?? 0)
        }
        last = now
        // colour patterns switched in Settings: repaint now, even while a tray still holds the sand still
        if patternsShown != Settings.patterns { patternsShown = Settings.patterns; motion.sandDirty = true }
        if motion.sandDirty {
            motion.repaint()
            upload(motion.pixels, to: texture, motion.gridSize.w, motion.gridSize.h)
            motion.sandDirty = false
        }
        // the shader is still compiling (first launch after install): keep the game going, draw once it's ready
        SandGPU.shared.warmUp()
        guard let pipeline = SandGPU.shared.pipeline else {
            // a still board draws only when asked: ask again until the shader is ready
            if view.isPaused { DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak view] in view?.setNeedsDisplay() } }
            return
        }
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let cmd = queue.makeCommandBuffer(), let enc = cmd.makeRenderCommandEncoder(descriptor: pass) else { return }
        let f = { (c: RGBA) in SIMD4<Float>(Float(c.r), Float(c.g), Float(c.b), 1) }
        // the web's reveal: fades in over 0.7 s, dropping 10 pt into place; a sheen crosses from 0.35 s to 1.15 s
        var rv: Float = 0, dy: Float = 0, sheen: Float = -1e6
        if let t = motion.reveal {
            let u = min(1, t / 0.7), e = 1 - pow(1 - u, 3)
            rv = Float(max(0.001, e)); dy = Float((1 - e) * 10)
            let sw = (t - 0.35) / 0.8
            if sw > 0 && sw < 1 { sheen = Float(-side * 0.5 + sw * side * 2) }
        }
        var u = Uniforms(well: f(motion.well), wellLine: f(motion.wellLine), side: Float(side),
                         scale: Float(view.contentScaleFactor), reveal: rv, revealDY: dy, sheenX: sheen)
        if let fo = motion.focus, fo.amount > 0, fo.shades.count >= 4 {
            // the shades as stored in the texture (8-bit), so the shader's match is exact
            let q = { (c: RGBA) in SIMD4<Float>(Float((c.r * 255).rounded()) / 255, Float((c.g * 255).rounded()) / 255, Float((c.b * 255).rounded()) / 255, 1) }
            u.focus0 = q(fo.shades[0]); u.focus1 = q(fo.shades[1]); u.focus2 = q(fo.shades[2]); u.focus3 = q(fo.shades[3])
            u.focusAmt = Float(fo.amount); u.glow = Float(0.55 + 0.45 * sin(now * 4.2))
        }
        enc.setRenderPipelineState(pipeline)
        enc.setFragmentTexture(texture, index: 0)
        enc.setFragmentTexture(startTexture, index: 1)
        enc.setFragmentBytes(&u, length: MemoryLayout<Uniforms>.stride, index: 0)
        enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        enc.endEncoding()
        cmd.present(drawable)
        cmd.commit()
    }
}
