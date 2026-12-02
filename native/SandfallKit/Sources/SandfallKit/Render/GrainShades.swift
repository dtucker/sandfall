import Foundation

/// How the sand is coloured: each palette colour has four shades, and each grain keeps one of them for life, so the
/// picture looks the same before and after it moves. Ports of the web's `shades` and `crispGrains`.
public enum GrainShades {
    /// A palette colour's four shades, darkest first (`shades`): 84% and 94% of it, then 3% and 12% towards white.
    public static func shades(_ rgb: UInt32) -> [UInt32] {
        let r = Double(rgb >> 16 & 255), g = Double(rgb >> 8 & 255), b = Double(rgb & 255)
        return [0.84, 0.94, 1.03, 1.12].map { f in
            let m = { (v: Double) -> UInt32 in
                UInt32((f <= 1 ? v * f : v + (255 - v) * (f - 1)).rounded(.toNearestOrAwayFromZero))
            }
            return m(r) << 16 | m(g) << 8 | m(b)
        }
    }

    /// Each grain's shade (0...3), indexed by grain id, for sand as a level starts (`crispGrains`): a calm texture
    /// inside each colour from a hash of the grain's place, a light edge where a different colour sits above or to
    /// the left, and a dark edge where one sits below or to the right. Grains that aren't sand get 1.
    public static func crisp(_ s: Sand) -> [UInt8] {
        var out = [UInt8](repeating: 1, count: s.gc.count)
        let W = s.width, H = s.height, sand = Sand.Kind.sand.rawValue
        func diff(_ g: Int, _ x: Int, _ y: Int) -> Bool {
            if x < 0 || y < 0 || x >= W || y >= H { return false }
            let h = s.cell[y * W + x]
            return h >= 0 && s.gkd[Int(h)] == sand && s.gc[Int(h)] != s.gc[g]
        }
        for y in 0..<H { for x in 0..<W {
            let id = s.cell[y * W + x]
            if id < 0 { continue }
            let g = Int(id)
            if s.gkd[g] != sand { continue }
            out[g] = textureShade(x: x, y: y)
            if diff(g, x, y - 1) || diff(g, x - 1, y) { out[g] = 3 }
            else if diff(g, x, y + 1) || diff(g, x + 1, y) { out[g] = 0 }
        } }
        return out
    }

    /// The calm texture: 8% darkest, 42% dark, 43% light, 7% lightest, from a hash of (x, y).
    public static func textureShade(x: Int, y: Int) -> UInt8 {
        // the web computes x*374761393 + y*668265263 in doubles (exact below 2^53), then takes it mod 2^32
        var h = UInt32(truncatingIfNeeded: Int64(x) * 374761393 + Int64(y) * 668265263)
        h = (h ^ (h >> 13)) &* 1274126177
        let r = Double(h ^ (h >> 16)) / 4294967296
        return r < 0.08 ? 0 : r < 0.5 ? 1 : r < 0.93 ? 2 : 3
    }
}
