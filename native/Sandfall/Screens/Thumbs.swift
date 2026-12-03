import SandfallKit
import SwiftUI
import UIKit

/// Gallery thumbnails and title posters, made once and kept.
@MainActor
enum Thumbs {
    private static var cache: [Int: Image] = [:]
    private static var posters: [String: Image] = [:]

    /// A level's picture, one pixel per grain (draw it with `.interpolation(.none)` so it stays crisp). Pour levels
    /// show their bonus scene, as the web gallery does (`mapThumb`).
    static func image(_ n: Int) -> Image {
        if let i = cache[n] { return i }
        let pic = GameData.shared.thumbPicture(n)
        let s = pic.size
        var px = [UInt8](repeating: 255, count: s * s * 4)
        for i in 0..<(s * s) {
            let c = pic.palette[Int(pic.pixels[i])]
            px[i * 4] = UInt8(c >> 16 & 255); px[i * 4 + 1] = UInt8(c >> 8 & 255); px[i * 4 + 2] = UInt8(c & 255)
        }
        let cg = CGImage(width: s, height: s, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: s * 4,
                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                         provider: CGDataProvider(data: Data(px) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        let img = Image(decorative: cg, scale: 1)
        cache[n] = img
        return img
    }

    /// The world's title poster (exported from the web, `Themes/posters/world-NN-<size>.pdf`), drawn to fill a
    /// width x height area: the export whose shape is nearest, scaled to cover the area, kept to its bottom edge
    /// (where the poster meets the words) and centred across.
    static func poster(world w: Int, width: Double, height: Double, scale: Double) -> Image? {
        guard width > 10, height > 10 else { return nil }
        let key = "\(w)-\(Int(width))-\(Int(height))"
        if let p = posters[key] { return p }
        let sizes: [(name: String, W: Double, H: Double)] = [("se", 375, 247), ("phone", 393, 425), ("max", 440, 513), ("ipad", 1024, 792)]
        let want = width / height
        let best = sizes.min { abs(log($0.W / $0.H / want)) < abs(log($1.W / $1.H / want)) }!
        let url = Bundle.main.resourceURL!.appendingPathComponent(String(format: "Themes/posters/world-%02d-%@.pdf", w + 1, best.name))
        guard let doc = CGPDFDocument(url as CFURL), let page = doc.page(at: 1) else { return nil }
        let box = page.getBoxRect(.mediaBox)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = scale
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: fmt).image { ctx in
            let k = max(width / box.width, height / box.height)
            let c = ctx.cgContext
            c.translateBy(x: (width - box.width * k) / 2, y: height)   // bottom edges meet
            c.scaleBy(x: k, y: -k)
            c.translateBy(x: -box.minX, y: -box.minY)
            c.drawPDFPage(page)
        }
        let i = Image(uiImage: img)
        posters[key] = i
        return i
    }
}

extension GameData {
    /// The picture a level's gallery frame shows: the bonus scene for pour levels, else the level's picture.
    func thumbPicture(_ n: Int) -> Picture {
        if level(n).mode == .pour, let b = bonusPicture(n) { return b }
        return picture(n, kind: .level) ?? bonusPicture(n)!
    }
}
