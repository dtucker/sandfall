import MetalKit
import SwiftUI

/// The picture well in Metal: the sand, one texel per grain, scaled up crisp over the striped empty well, and the
/// finished picture fading back in. Its display link (120 Hz where the screen allows) is the board's clock: each
/// frame advances `BoardMotion`, which steps the game at a fixed 60 Hz and animates everything else per frame.
struct SandView: UIViewRepresentable {
    let motion: BoardMotion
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

@MainActor
final class SandRenderer: NSObject, @preconcurrency MTKViewDelegate {
    let device = MTLCreateSystemDefaultDevice()!
    private lazy var queue = device.makeCommandQueue()!
    private lazy var pipeline: MTLRenderPipelineState = {
        let lib = device.makeDefaultLibrary()!
        let d = MTLRenderPipelineDescriptor()
        d.vertexFunction = lib.makeFunction(name: "sandVertex")
        d.fragmentFunction = lib.makeFunction(name: "sandFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm
        return try! device.makeRenderPipelineState(descriptor: d)
    }()
    private var texture: MTLTexture?, startTexture: MTLTexture?
    private weak var motion: BoardMotion?
    private var side = 1.0
    private var last: CFTimeInterval?

    /// Matches `WellUniforms` in Sand.metal.
    struct Uniforms {
        var well: SIMD4<Float>; var wellLine: SIMD4<Float>
        var side: Float; var scale: Float; var reveal: Float; var revealDY: Float; var sheenX: Float
    }

    func attach(motion: BoardMotion, side: Double) {
        let fresh = self.motion !== motion
        self.motion = motion; self.side = side
        guard fresh else { return }
        let s = motion.scene, W = s.engine.GW, H = s.engine.GH
        func make() -> MTLTexture {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: W, height: H, mipmapped: false)
            d.usage = .shaderRead
            return device.makeTexture(descriptor: d)!
        }
        texture = make(); startTexture = make()
        upload(s.startPixels, to: startTexture!, W, H)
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
        let s = motion.scene
        if motion.sandDirty {
            s.paint()
            upload(s.pixels, to: texture, s.engine.GW, s.engine.GH)
            motion.sandDirty = false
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
        var u = Uniforms(well: f(s.theme.cv("well")), wellLine: f(s.theme.cv("wellLine")), side: Float(side),
                         scale: Float(view.contentScaleFactor), reveal: rv, revealDY: dy, sheenX: sheen)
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
