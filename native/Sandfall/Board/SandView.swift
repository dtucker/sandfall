import MetalKit
import SwiftUI

/// The picture well in Metal: the sand, one texel per grain, scaled up crisp over the striped empty well. N6 draws
/// it once (still board); N7 turns on the 120 Hz loop and interpolated falling grains.
struct SandView: UIViewRepresentable {
    let scene: BoardScene
    /// The picture's side in points.
    let side: Double

    func makeCoordinator() -> SandRenderer { SandRenderer() }

    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: context.coordinator.device)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.isPaused = true
        v.enableSetNeedsDisplay = true
        v.preferredFramesPerSecond = 120
        v.isOpaque = true
        v.delegate = context.coordinator
        v.accessibilityIdentifier = "sand"
        context.coordinator.update(scene: scene, side: side)
        return v
    }

    func updateUIView(_ v: MTKView, context: Context) {
        context.coordinator.update(scene: scene, side: side)
        v.setNeedsDisplay()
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
    private var texture: MTLTexture?
    private weak var scene: BoardScene?
    private var side = 1.0

    /// Matches `WellUniforms` in Sand.metal.
    struct Uniforms { var well: SIMD4<Float>; var wellLine: SIMD4<Float>; var side: Float; var scale: Float }

    func update(scene: BoardScene, side: Double) {
        self.scene = scene; self.side = side
        let W = scene.engine.GW, H = scene.engine.GH
        if texture == nil || texture!.width != W || texture!.height != H {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: W, height: H, mipmapped: false)
            d.usage = .shaderRead
            texture = device.makeTexture(descriptor: d)
        }
        scene.pixels.withUnsafeBytes { b in
            texture!.replace(region: MTLRegionMake2D(0, 0, W, H), mipmapLevel: 0, withBytes: b.baseAddress!, bytesPerRow: W * 4)
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { view.setNeedsDisplay() }

    func draw(in view: MTKView) {
        guard let scene, let texture, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let cmd = queue.makeCommandBuffer(), let enc = cmd.makeRenderCommandEncoder(descriptor: pass) else { return }
        let f = { (c: RGBA) in SIMD4<Float>(Float(c.r), Float(c.g), Float(c.b), 1) }
        var u = Uniforms(well: f(scene.theme.cv("well")), wellLine: f(scene.theme.cv("wellLine")), side: Float(side),
                         scale: Float(view.contentScaleFactor))
        enc.setRenderPipelineState(pipeline)
        enc.setFragmentTexture(texture, index: 0)
        enc.setFragmentBytes(&u, length: MemoryLayout<Uniforms>.stride, index: 0)
        enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        enc.endEncoding()
        cmd.present(drawable)
        cmd.commit()
    }
}
