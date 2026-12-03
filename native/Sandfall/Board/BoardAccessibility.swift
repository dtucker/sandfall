import SandfallKit
import SwiftUI

/// VoiceOver over the board (QUALITY.md 3): the picture, and every jar and pot where it stands, named by colour and
/// how full it is ("Red jar, half full"; "Blue pot, 3 cells, empty"). Built only while VoiceOver runs, refreshed
/// twice a second as jars move. Double-tapping a jar on a belt line sends it, as a tap would.
struct BoardAccessibility: View {
    let motion: BoardMotion
    let L: BoardLayout

    var body: some View {
        if A11y.shared.voiceOver {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .frame(width: L.P, height: L.P)
                        .offset(x: L.picX, y: L.picY)
                        .accessibilityElement()
                        .accessibilityLabel("Picture in sand, \(Self.percent(motion.board)) drained")
                    ForEach(items(), id: \.id) { it in
                        Color.clear
                            .frame(width: it.rect.width, height: it.rect.height)
                            .offset(x: it.rect.minX, y: it.rect.minY)
                            .accessibilityElement()
                            .accessibilityLabel(it.label)
                            .accessibilityAddTraits(it.tap ? .isButton : [])
                            .accessibilityAction { if it.tap { motion.touchDown(it.center); motion.touchUp() } }
                    }
                }
                .frame(width: L.W, height: L.H, alignment: .topLeading)
            }
        }
    }

    struct Item { let id: Int; let rect: CGRect; let label: String; let tap: Bool
        var center: CGPoint { CGPoint(x: rect.midX, y: rect.midY) } }

    private func items() -> [Item] {
        let b = motion.board, e = motion.scene.engine
        var out: [Item] = []
        func jarRect(_ j: PlayJar) -> CGRect {
            let lk = motion.look(j), box = L.jarBox(j.type, engine: e)
            return CGRect(x: lk.px - box.w / 2, y: lk.py, width: box.w, height: box.h)
        }
        for (q, line) in b.queues.enumerated() {
            for (k, j) in line.enumerated() {
                out.append(Item(id: j.index, rect: jarRect(j), label: label(j, extra: k == 0 ? "line \(q + 1), next" : "line \(q + 1)"), tap: k == 0))
            }
        }
        for j in b.belt { out.append(Item(id: j.index, rect: jarRect(j), label: label(j, extra: "on the belt"), tap: false)) }
        for p in b.pieces {
            if let j = p.jar {
                if p.isShape {
                    let at = motion.drawnPiece(p), o = L.trayOrigin(r: at.r, c: at.c)
                    let rs = p.cells.map { $0[0] }, cs = p.cells.map { $0[1] }
                    let r = CGRect(x: o.x + Double(cs.min()!) * L.cellW, y: o.y + Double(rs.min()!) * L.rowH,
                                   width: Double(cs.max()! - cs.min()! + 1) * L.cellW, height: Double(rs.max()! - rs.min()! + 1) * L.rowH)
                    out.append(Item(id: j.index, rect: r, label: label(j, noun: "pot", extra: "\(p.cells.count) cells"), tap: false))
                } else {
                    out.append(Item(id: j.index, rect: jarRect(j), label: label(j, extra: p.r < 0.5 ? "on the top edge" : nil), tap: false))
                }
            } else {
                let at = motion.drawnPiece(p), o = L.trayOrigin(r: at.r, c: at.c)
                out.append(Item(id: 10_000 + p.index, rect: CGRect(x: o.x, y: o.y, width: L.cellW, height: L.rowH), label: "Stone", tap: false))
            }
        }
        return out
    }

    private func label(_ j: PlayJar, noun: String = "jar", extra: String? = nil) -> String {
        let name = j.c >= 0 ? ColourNames.name(motion.scene.colour(j.c)) : "Any colour"
        let f = j.cap > 0 ? Double(j.got) / Double(j.cap) : 0
        let full = f <= 0 ? "empty" : f >= 1 ? "full" : f < 0.35 ? "a little sand" : f < 0.65 ? "half full" : "nearly full"
        return "\(name) \(noun), \(full)" + (extra.map { ", \($0)" } ?? "")
    }

    static func percent(_ b: Board) -> String {
        let done = b.totalGrains > 0 ? 1 - Double(b.remaining) / Double(b.totalGrains) : 0
        return "\(Int((done * 100).rounded())) percent"
    }
}

/// Everyday names for sand colours, for VoiceOver: the nearest of a short list.
enum ColourNames {
    static let names: [(String, Double, Double, Double)] = [
        ("Red", 0.80, 0.18, 0.16), ("Dark red", 0.50, 0.10, 0.12), ("Orange", 0.95, 0.52, 0.15), ("Yellow", 0.97, 0.82, 0.20),
        ("Gold", 0.80, 0.62, 0.20), ("Green", 0.25, 0.62, 0.28), ("Dark green", 0.12, 0.33, 0.20), ("Lime", 0.62, 0.82, 0.25),
        ("Teal", 0.10, 0.55, 0.55), ("Light blue", 0.50, 0.75, 0.92), ("Blue", 0.18, 0.38, 0.80), ("Navy", 0.10, 0.14, 0.35),
        ("Purple", 0.50, 0.28, 0.65), ("Lilac", 0.75, 0.62, 0.88), ("Pink", 0.95, 0.55, 0.70), ("Magenta", 0.85, 0.15, 0.55),
        ("Brown", 0.48, 0.30, 0.18), ("Tan", 0.80, 0.66, 0.48), ("Cream", 0.96, 0.92, 0.80), ("White", 0.98, 0.98, 0.98),
        ("Light grey", 0.78, 0.78, 0.78), ("Grey", 0.50, 0.50, 0.52), ("Dark grey", 0.27, 0.27, 0.29), ("Black", 0.08, 0.08, 0.09),
    ]
    static func name(_ c: RGBA) -> String {
        names.min { d($0, c) < d($1, c) }!.0
    }
    private static func d(_ n: (String, Double, Double, Double), _ c: RGBA) -> Double {
        // weighted RGB distance (close enough for naming)
        let dr = n.1 - c.r, dg = n.2 - c.g, db = n.3 - c.b
        return 2 * dr * dr + 4 * dg * dg + 3 * db * db
    }
}
