import AVFoundation
import SwiftUI
import WidgetKit
import XCTest
import SandfallKit
@testable import Sandfall

/// N14: the keepsake video and the widget. Plays levels to the win without a screen, makes their videos, checks
/// length and size, and writes a strip of frames from each (and the widget in every size) for review.
@MainActor
final class KeepsakeTests: XCTestCase {
    func play(_ n: Int) -> BoardMotion {
        let m = BoardMotion(scene: BoardScene(level: n), autoplay: true)
        m.use(m.scene.layout(width: 393, height: 697))
        var t = 0.0
        while t < 400 && !m.status.won { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        return m
    }

    func testKeepsakeVideos() async throws {
        for n in [0, 2, 1102] {   // belt, blocks, and a later world that has an autoplay script (one its bot wins in under 400 s)
            let m = play(n)
            XCTAssertTrue(m.status.won, "level \(n) won")
            XCTAssertGreaterThan(m.keepsake.frames.count, 10, "level \(n) snapshots")
            XCTAssertLessThan(m.keepsake.frames.count, KeepsakeRecorder.cap)
            let spec = try XCTUnwrap(m.keepsake.spec(scene: m.scene, title: m.board.level.name, subtitle: "\(m.scene.theme.name) · Sandfall"))
            // the drain ends with (nearly) no sand left
            XCTAssertLessThan(spec.grains.last ?? 0, (spec.grains.first ?? 0) / 10, "level \(n) drains")

            let t0 = Date()
            let url = try await KeepsakeVideo.make(spec)
            let took = Date().timeIntervalSince(t0)
            let asset = AVURLAsset(url: url)
            let duration = try await asset.load(.duration).seconds
            XCTAssertEqual(duration, KeepsakeVideo.duration, accuracy: 0.1, "level \(n) length")
            let tracks = try await asset.loadTracks(withMediaType: .video)
            let track = try XCTUnwrap(tracks.first)
            let size = try await track.load(.naturalSize)
            XCTAssertEqual(size, KeepsakeVideo.size)
            let bytes = (try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int) ?? 0
            print("keepsake \(n): \(spec.frames.count) snapshots, \(bytes / 1024) KB, made in \(String(format: "%.2f", took)) s")
            XCTAssertLessThan(bytes, 8_000_000)

            // frames for review: whole, draining, nearly empty, coming back, whole again
            let gen = AVAssetImageGenerator(asset: asset)
            gen.requestedTimeToleranceBefore = .zero; gen.requestedTimeToleranceAfter = .zero
            var shots: [CGImage] = []
            for s in [0.2, 1.1, 1.8, 2.5, 3.2, 3.5, 3.9] {
                shots.append(try await gen.image(at: CMTime(seconds: s, preferredTimescale: 600)).image)
            }
            save(strip(shots), name: "keepsake-\(n)")
            copy(url, name: "keepsake-\(n)")
        }
    }

    func testDrainPlanOnlyDrains() {
        // an undo brings sand back (950 → 960): the video skips it and never fills up again
        let g = [1000, 1000, 990, 950, 960, 900, 700, 700, 500, 300, 100, 20, 20]
        let p = KeepsakeVideo.drainPlan(grains: g, steps: 10)
        XCTAssertEqual(p.count, 10)
        XCTAssertEqual(p.first, 0)
        XCTAssertEqual(g[p.last!], 20)
        XCTAssertFalse(p.contains(4))
        for (a, b) in zip(p, p.dropFirst()) { XCTAssertGreaterThanOrEqual(g[a], g[b]) }
    }

    func testRecorderStaysSmall() {
        let r = KeepsakeRecorder(), scene = BoardScene(level: 0)
        for _ in 0..<20_000 { r.record(scene) }
        XCTAssertLessThan(r.frames.count, KeepsakeRecorder.cap)
        XCTAssertGreaterThan(r.frames.count, KeepsakeRecorder.cap / 2 - 2)
    }

    func testWidgetLink() {
        XCTAssertEqual(WidgetFeed.level(from: WidgetFeed.link(777)), 777)
        XCTAssertNil(WidgetFeed.level(from: URL(string: "https://example.com/level/3")!))
    }

    /// Every widget size, light and dark worlds and the empty state, at iPhone 16 and SE widget sizes.
    func testWidgetFaces() throws {
        let sizes: [(String, [WidgetFamily: CGSize])] = [
            ("16", [.systemSmall: CGSize(width: 170, height: 170), .systemMedium: CGSize(width: 364, height: 170), .systemLarge: CGSize(width: 364, height: 382)]),
            ("SE", [.systemSmall: CGSize(width: 148, height: 148), .systemMedium: CGSize(width: 321, height: 148), .systemLarge: CGSize(width: 321, height: 324)]),
        ]
        var p = GameProgress([String: String]())
        for k in 0..<15 { p.recordWin(k, stars: 2) }
        for n in [14, 1144] {
            let scene = BoardScene(level: n)
            let snap = WidgetPublisher.snapshot(for: scene, progress: p)
            let img = try XCTUnwrap(WidgetPublisher.png(scene).flatMap(UIImage.init(data:)))
            XCTAssertEqual(img.size, CGSize(width: 192, height: 192))
            for (tag, set) in sizes {
                var row: [CGImage] = []
                for f in [WidgetFamily.systemSmall, .systemMedium, .systemLarge] {
                    row.append(try render(SandfallWidgetContent(snapshot: snap, picture: img, family: f, inWidget: false), set[f]!))
                }
                save(strip(row, scale: 1), name: "widget-\(n)-\(tag)")
            }
        }
        let empty = try render(SandfallWidgetContent(snapshot: nil, picture: nil, family: .systemSmall, inWidget: false), CGSize(width: 170, height: 170))
        save(empty, name: "widget-empty")
    }

    // MARK: - helpers

    private func render(_ v: some View, _ size: CGSize) throws -> CGImage {
        let r = ImageRenderer(content: v.frame(width: size.width, height: size.height).clipShape(RoundedRectangle(cornerRadius: 22)))
        r.scale = 3
        return try XCTUnwrap(r.cgImage)
    }

    /// Images side by side on grey, scaled.
    private func strip(_ images: [CGImage], scale: Double = 1.0 / 3) -> CGImage {
        let gap = 24.0
        let ws = images.map { Double($0.width) * scale }, h = images.map { Double($0.height) * scale }.max() ?? 1
        let W = ws.reduce(0, +) + gap * Double(images.count + 1), H = h + gap * 2
        let ctx = CGContext(data: nil, width: Int(W), height: Int(H), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(gray: 0.5, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        ctx.interpolationQuality = .high
        var x = gap
        for (im, w) in zip(images, ws) {
            let ih = Double(im.height) * scale
            ctx.draw(im, in: CGRect(x: x, y: gap + (h - ih), width: w, height: ih)); x += w + gap
        }
        return ctx.makeImage()!
    }

    static var dir: URL? {
        let env = ProcessInfo.processInfo.environment
        guard let d = env["SCREENSHOT_DIR"], !d.isEmpty else { return nil }
        try? FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: true)
        return URL(fileURLWithPath: d)
    }
    static var device: String { ProcessInfo.processInfo.environment["SCREENSHOT_DEVICE"] ?? "device" }

    /// Kept in the result bundle (CI pulls the PNGs and the video out of it) and, when set, in SCREENSHOT_DIR.
    func save(_ img: CGImage, name: String) {
        let att = XCTAttachment(image: UIImage(cgImage: img)); att.name = name; att.lifetime = .keepAlways; add(att)
        guard let dir = Self.dir, let png = UIImage(cgImage: img).pngData() else { return }
        try? png.write(to: dir.appendingPathComponent("\(Self.device)-\(name).png"))
    }
    func copy(_ url: URL, name: String) {
        let att = XCTAttachment(contentsOfFile: url, uniformTypeIdentifier: "public.mpeg-4")
        att.name = name; att.lifetime = .keepAlways; add(att)
        guard let dir = Self.dir else { return }
        let to = dir.appendingPathComponent("\(Self.device)-\(name)")
        try? FileManager.default.removeItem(at: to)
        try? FileManager.default.copyItem(at: url, to: to)
    }
}
