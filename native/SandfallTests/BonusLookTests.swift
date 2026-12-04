import SwiftUI
import XCTest
import SandfallKit
@testable import Sandfall

/// Dan's bonus-level notes (Dec 3): a filled tilt pot tops up, crouches and hops away instead of vanishing; the
/// pour colours are jars that show what's left (lid always in colour, a sliver kept until truly empty); pour and
/// tilt make the sand hiss. Plays the scripted levels without a screen and draws the moments for review.
@MainActor
final class BonusLookTests: XCTestCase {
    func testTiltPotsPopInsteadOfVanishing() throws {
        let m = BonusMotion(level: 26, autoplay: true)
        let L = BonusLayout(tilt: true, availW: 393, availH: 700)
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

    func testPourJarsShowWhatsLeft() throws {
        let theme = GameData.shared.theme(level: 8), red = RGBA(hex: 0xd94f30), blue = RGBA(hex: 0x2a5bb8)
        let row = HStack(spacing: 10) {
            ForEach(Array([(red, 1.0, false), (red, 0.6, true), (blue, 0.3, false), (blue, 0.04, false), (red, 0.0, false)].enumerated()), id: \.offset) { _, v in
                PourJar(colour: v.0, paper: theme.cv("paper"), ink: theme.fg, left: v.1, selected: v.2, accent: theme.accent)
            }
        }
        .padding(16).background(theme.page.color)
        let r = ImageRenderer(content: row); r.scale = 3
        save(try XCTUnwrap(r.cgImage), name: "pour-jars")

        // pouring for real: the colour's share drops, and the sound follows (no crash with sound on)
        let m = BonusMotion(level: 8, autoplay: true)
        guard case .pour(let b) = m.kind else { return XCTFail("pour level") }
        let start = b.left
        var t = 0.0
        while t < 20 { m.frame(dt: 1.0 / 120); t += 1.0 / 120 }
        XCTAssertLessThan(b.left.reduce(0, +), start.reduce(0, +), "sand was poured")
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
