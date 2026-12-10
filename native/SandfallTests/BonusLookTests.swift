import SwiftUI
import XCTest
import SandfallKit
@testable import Sandfall

/// Dan's bonus-level notes (Dec 3): a filled tilt pot tops up, crouches and hops away instead of vanishing.
/// Plays the scripted level without a screen and draws the moments for review.
@MainActor
final class BonusLookTests: XCTestCase {
    func testTiltPotsPopInsteadOfVanishing() throws {
        let m = BonusMotion(level: 26, autoplay: true)
        let L = BonusLayout(availW: 393, availH: 700)
        m.side = L.P
        var t = 0.0, maxPopping = 0, frames: [CGImage] = []
        // play to the first finished pot, then draw it at a few moments of its pop
        while t < 120 && m.popping.isEmpty { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        XCTAssertFalse(m.popping.isEmpty, "a finished pot pops")
        var shot = 0.0, marks = [0.0, 0.1, 0.22, 0.3, 0.42, 0.55, 0.7]
        while !marks.isEmpty && shot < 1 {
            if shot >= marks[0] { frames.append(try render(BonusChrome(m: m, L: L), L)); marks.removeFirst() }
            m.frame(dt: 1.0 / 120); shot += 1.0 / 120
            maxPopping = max(maxPopping, m.popping.count)
        }
        XCTAssertGreaterThanOrEqual(maxPopping, 1)
        save(strip(frames), name: "tilt-pop")
        // to the end: every pop finishes, and the result card waits for the last one
        while t < 200 && !m.status.won { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        XCTAssertTrue(m.status.won)
        XCTAssertTrue(m.popping.isEmpty, "the last pot has popped before the card")
    }

    // MARK: - helpers

    private func render(_ chrome: BonusChrome, _ L: BonusLayout) throws -> CGImage {
        let v = Canvas { g, _ in chrome.draw(&g) }
            .frame(width: L.W, height: L.H)
            .background(chrome.m.theme.page.color)
        let r = ImageRenderer(content: v); r.scale = 2
        return try XCTUnwrap(r.cgImage)
    }

    /// The pot's part of each frame (under the picture), side by side.
    private func strip(_ images: [CGImage]) -> CGImage {
        let crop = images.compactMap { im -> CGImage? in
            let top = Int(Double(im.height) * 0.62)
            return im.cropping(to: CGRect(x: 0, y: top, width: im.width, height: im.height - top))
        }
        let w = crop.map(\.width).reduce(0, +) + 12 * (crop.count + 1), h = (crop.map(\.height).max() ?? 1) + 24
        let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(gray: 0.5, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        var x = 12
        for im in crop { ctx.draw(im, in: CGRect(x: x, y: 12, width: im.width, height: im.height)); x += im.width + 12 }
        return ctx.makeImage()!
    }

    private func save(_ img: CGImage, name: String) {
        let att = XCTAttachment(image: UIImage(cgImage: img)); att.name = name; att.lifetime = .keepAlways; add(att)
    }
}
