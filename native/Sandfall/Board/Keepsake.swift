import AVFoundation
import CoreGraphics
import Foundation
import SandfallKit
import UIKit

/// N14: the keepsake. While a level is played, `KeepsakeRecorder` keeps small snapshots of the sand (one byte a
/// cell); on a win, `KeepsakeVideo` turns them into a 4-second video of the picture draining away and coming back
/// whole, in the world's colours, to share or save to Photos from the win card.
@MainActor
final class KeepsakeRecorder {
    /// Snapshots of the sand: one byte a cell (`BoardScene.codes`), and how many grains were left at each.
    private(set) var frames: [[UInt8]] = []
    private(set) var grains: [Int] = []
    private var every = 3, ticks = 0
    /// At most this many snapshots (192x192 bytes each, about 37 KB): when full, every other one goes and the
    /// recorder samples half as often, so any length of play fits in a few MB.
    static let cap = 160

    func record(_ scene: BoardScene, force: Bool = false) {
        ticks += 1
        guard force || ticks % every == 0 else { return }
        let s = scene.codes()
        frames.append(s.codes); grains.append(s.grains)
        if frames.count >= Self.cap {
            frames = stride(from: 0, to: frames.count, by: 2).map { frames[$0] }
            grains = stride(from: 0, to: grains.count, by: 2).map { grains[$0] }
            every *= 2
        }
    }

    /// Everything the video needs, as plain values (it is made off the main thread).
    func spec(scene: BoardScene, title: String, subtitle: String) -> KeepsakeVideo.Spec? {
        record(scene, force: true)
        guard frames.count >= 2 else { return nil }
        let t = scene.theme
        return KeepsakeVideo.Spec(
            level: scene.n, width: scene.engine.GW, height: scene.engine.GH,
            frames: frames, grains: grains, start: scene.startCodes, table: scene.codeTable(),
            page: t.page.argb, well: t.cv("well").argb, ink: t.token("fg").argb, muted: t.token("muted").argb,
            accent: t.token("accent").argb,
            title: title, subtitle: subtitle,
            titleFont: t.bodyFamily.flatMap { Fonts.postscript(family: $0, weight: 700) },
            bodyFont: t.bodyFamily.flatMap { Fonts.postscript(family: $0, weight: 400) })
    }
}

extension RGBA {
    /// 0xAARRGGBB.
    var argb: UInt32 {
        let (r, g, b, a) = rgba8
        return UInt32(a) << 24 | UInt32(r) << 16 | UInt32(g) << 8 | UInt32(b)
    }
}

extension BoardScene {
    /// The sand as one byte a cell: 0 empty, 1 floor, 2 + colour * 4 + shade a grain; and the number of grains.
    func codes() -> (codes: [UInt8], grains: Int) {
        let s = board.sand
        var out = [UInt8](repeating: 0, count: s.width * s.height), n = 0
        for i in 0..<(s.width * s.height) {
            let id = s.cell[i]
            if id >= 0 {
                let g = Int(id)
                out[i] = UInt8(truncatingIfNeeded: 2 + Int(s.gc[g]) * 4 + Int(grainShade[g])); n += 1
            } else if s.wall[i] { out[i] = 1 }
        }
        return (out, n)
    }
    /// The colour of each code, 0xAARRGGBB (0: clear, the well shows; 1: the theme's floor colour).
    func codeTable() -> [UInt32] {
        var t = [UInt32](repeating: 0, count: 256)
        t[1] = theme.cv("wall").argb
        for (c, sh) in shades.enumerated() where 2 + c * 4 + 3 < 256 {
            for (k, v) in sh.enumerated() { t[2 + c * 4 + k] = v.argb }
        }
        return t
    }
}

enum KeepsakeVideo {
    struct Spec: Sendable {
        let level: Int, width: Int, height: Int
        let frames: [[UInt8]], grains: [Int], start: [UInt8], table: [UInt32]
        let page: UInt32, well: UInt32, ink: UInt32, muted: UInt32, accent: UInt32
        let title: String, subtitle: String
        let titleFont: String?, bodyFont: String?
    }

    /// Portrait 4:5, the shape Messages and Photos show best; 5 video pixels a grain (192 grains → 960).
    static let size = CGSize(width: 1080, height: 1350)
    static let fps: Int32 = 30
    /// Seconds: the whole picture, draining, empty, the picture fading back, the whole picture again.
    static let beats: [Double] = [0.5, 2.4, 0.3, 0.5, 0.3]
    static var duration: Double { beats.reduce(0, +) }

    /// Writes the video to Caches (replacing the last one) and returns its URL.
    static func make(_ spec: Spec) async throws -> URL {
        try await Task.detached(priority: .userInitiated) { try render(spec) }.value
    }

    /// Which snapshot shows at each moment of the drain: the snapshots that set a new low in grains (an undo
    /// brings sand back; the video only ever drains), picked by how much sand is gone, eased in and out.
    static func drainPlan(grains: [Int], steps: Int) -> [Int] {
        var keep: [Int] = [], low = Int.max
        for (i, g) in grains.enumerated() where g < low || i == 0 { keep.append(i); low = min(low, g) }
        guard let first = keep.first, let last = keep.last, steps > 0 else { return [] }
        let g0 = Double(grains[first]), g1 = Double(grains[last])
        var out: [Int] = [], k = 0
        for s in 0..<steps {
            let p = Double(s) / Double(max(1, steps - 1))
            let e = p * p * (3 - 2 * p)
            let target = g0 + (g1 - g0) * e
            while k + 1 < keep.count && Double(grains[keep[k + 1]]) >= target { k += 1 }
            // the next snapshot down may be closer
            if k + 1 < keep.count, abs(Double(grains[keep[k + 1]]) - target) < abs(Double(grains[keep[k]]) - target) { out.append(keep[k + 1]) }
            else { out.append(keep[k]) }
        }
        return out
    }

    nonisolated static func render(_ spec: Spec) throws -> URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("Jar Nouveau picture \(spec.level + 1).mp4")
        try? FileManager.default.removeItem(at: url)

        let W = Int(size.width), H = Int(size.height)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 6_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H,
        ])
        guard writer.canAdd(input) else { throw KeepsakeError.writer }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? KeepsakeError.writer }
        writer.startSession(atSourceTime: .zero)

        let layout = Layout(spec: spec)
        let background = try backdrop(spec, layout)
        let whole = try image(spec.start, spec)
        let images = try spec.frames.map { try image($0, spec) }

        // frame by frame: which snapshot, and how much of the whole picture over it
        typealias Step = (frame: Int?, fade: Double)
        var plan: [Step] = []
        let n = beats.map { Int(($0 * Double(fps)).rounded()) }
        let drain = drainPlan(grains: spec.grains, steps: n[1])
        let end: Int = drain.last ?? spec.frames.count - 1
        plan += [Step](repeating: (nil, 1.0), count: n[0])
        plan += drain.map { (frame: Optional($0), fade: 0.0) }
        plan += [Step](repeating: (end, 0.0), count: n[2])
        plan += (0..<n[3]).map { (frame: Optional(end), fade: Double($0 + 1) / Double(n[3])) }
        plan += [Step](repeating: (nil, 1.0), count: n[4])

        for (i, step) in plan.enumerated() {
            while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.005) }
            guard let pool = adaptor.pixelBufferPool else { throw KeepsakeError.writer }
            var pb: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb)
            guard let buffer = pb else { throw KeepsakeError.writer }
            CVPixelBufferLockBaseAddress(buffer, [])
            guard let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: W, height: H, bitsPerComponent: 8,
                                      bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            else { CVPixelBufferUnlockBaseAddress(buffer, []); throw KeepsakeError.writer }
            ctx.draw(background, in: CGRect(x: 0, y: 0, width: W, height: H))
            ctx.interpolationQuality = .none
            let pic = layout.picture
            if let k = step.frame { ctx.draw(images[k], in: pic) }
            if step.fade > 0 { ctx.setAlpha(step.fade); ctx.draw(whole, in: pic); ctx.setAlpha(1) }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(i), timescale: fps)) else {
                throw writer.error ?? KeepsakeError.writer
            }
        }
        input.markAsFinished()
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        guard writer.status == .completed else { throw writer.error ?? KeepsakeError.writer }
        return url
    }

    enum KeepsakeError: Error { case writer, image }

    /// Where things go, in Core Graphics coordinates (origin bottom left).
    struct Layout {
        let picture: CGRect, well: CGRect, text: CGRect
        init(spec: Spec) {
            let k = 5.0, w = Double(spec.width) * k, h = Double(spec.height) * k
            let x = (size.width - w) / 2, top = 96.0
            picture = CGRect(x: x, y: size.height - top - h, width: w, height: h)
            well = picture.insetBy(dx: -12, dy: -12)
            text = CGRect(x: x, y: 40, width: w, height: well.minY - 40 - 28)
        }
    }

    /// The page colour, the well behind the sand, and the words under it (drawn once).
    static func backdrop(_ spec: Spec, _ L: Layout) throws -> CGImage {
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1; fmt.opaque = true
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { r in
            let c = r.cgContext
            UIColor(argb: spec.page).setFill(); c.fill(CGRect(origin: .zero, size: size))
            // UIKit's y runs down: flip the layout's rects
            func flip(_ rc: CGRect) -> CGRect { CGRect(x: rc.minX, y: size.height - rc.maxY, width: rc.width, height: rc.height) }
            UIColor(argb: spec.well).setFill()
            UIBezierPath(roundedRect: flip(L.well), cornerRadius: 14).fill()
            let t = flip(L.text)
            let title = UIFont(name: spec.titleFont ?? "", size: 58) ?? .systemFont(ofSize: 58, weight: .bold)
            let body = UIFont(name: spec.bodyFont ?? "", size: 30) ?? .systemFont(ofSize: 30, weight: .regular)
            let para = NSMutableParagraphStyle(); para.lineBreakMode = .byTruncatingTail
            let a1: [NSAttributedString.Key: Any] = [.font: title, .foregroundColor: UIColor(argb: spec.ink), .paragraphStyle: para]
            let a2: [NSAttributedString.Key: Any] = [.font: body, .foregroundColor: UIColor(argb: spec.muted), .paragraphStyle: para]
            let s1 = NSAttributedString(string: spec.title, attributes: a1)
            let s2 = NSAttributedString(string: spec.subtitle, attributes: a2)
            let h1 = ceil(title.lineHeight), h2 = ceil(body.lineHeight)
            s1.draw(with: CGRect(x: t.minX, y: t.minY, width: t.width, height: h1), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
            s2.draw(with: CGRect(x: t.minX, y: t.minY + h1 + 8, width: t.width, height: h2), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
            // the accent rule, the game's signature under the words
            UIColor(argb: spec.accent).setFill()
            c.fill(CGRect(x: t.minX, y: t.minY + h1 + 8 + h2 + 18, width: 72, height: 6))
        }
        guard let cg = img.cgImage else { throw KeepsakeError.image }
        return cg
    }

    /// One snapshot as a picture, one pixel a grain (scaled up crisp when drawn).
    static func image(_ codes: [UInt8], _ spec: Spec) throws -> CGImage {
        var px = [UInt32](repeating: 0, count: codes.count)
        for i in 0..<codes.count {
            let v = spec.table[Int(codes[i])]
            // premultiplied-first, little-endian: BGRA in memory, which is 0xAARRGGBB as a UInt32
            let a = v >> 24
            if a == 255 || a == 0 { px[i] = a == 0 ? 0 : v; continue }
            let m = { (c: UInt32) -> UInt32 in (c * a + 127) / 255 }
            px[i] = a << 24 | m(v >> 16 & 255) << 16 | m(v >> 8 & 255) << 8 | m(v & 255)
        }
        let data = px.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let cg = CGImage(width: spec.width, height: spec.height, bitsPerComponent: 8, bitsPerPixel: 32,
                               bytesPerRow: spec.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                               bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
                               provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        else { throw KeepsakeError.image }
        return cg
    }
}
