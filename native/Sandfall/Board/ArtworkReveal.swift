import SandfallKit
import SwiftUI
import UIKit

/// M8 (Dan, Dec 2026): before a level, the real museum artwork shows where the picture will be, with its credit,
/// then softens into the sand version and play begins. Tap to skip. Shown the first time a level opens in each
/// launch (a restart goes straight to the sand). Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px),
/// credits: Resources/Reveal/credits.json.
struct ArtworkReveal: View {
    let level: Int, side: Double, theme: WorldTheme

    @State private var start = Date()
    @State private var skipped: Date?
    @State private var finished = false

    var body: some View {
        if !finished, let art = Self.image(level) {
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSince(start), fadeIn = 0.35, blendAt = fadeIn + Self.hold, blend = 1.1
                // after a tap, the blend starts right away and lasts a third as long
                let sk = skipped.map { tl.date.timeIntervalSince($0) }
                let b = sk.map { min(1, max(0, $0 / 0.35)) } ?? min(1, max(0, (t - blendAt) / blend))
                let alpha = min(1, t / fadeIn) * (1 - b)
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: art).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                        .frame(width: side, height: side).clipped()
                        .blur(radius: b * side / 40)
                    if let c = Self.credit(level) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(c.title).font(theme.body(weight: 700, size: 13)).lineLimit(2)
                            Text(c.line).font(theme.body(weight: 400, size: 11)).lineLimit(2)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
                        .padding(8)
                        .opacity(1 - min(1, b * 2))
                    }
                }
                .frame(width: side, height: side)
                .opacity(alpha)
            }
            .frame(width: side, height: side)
            .contentShape(Rectangle())
            .onTapGesture { if skipped == nil { skipped = Date(); after(0.4) } }
            .onAppear { start = Date(); after(0.35 + Self.hold + 1.15) }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Self.credit(level).map { "\($0.title). \($0.line)" } ?? "Artwork")
            .accessibilityHint("Tap to start")
            .accessibilityIdentifier("reveal")
        }
    }

    private func after(_ s: Double) { DispatchQueue.main.asyncAfter(deadline: .now() + s) { finished = true } }

    // MARK: - data

    /// How long the artwork rests before it blends into sand.
    static let hold = 1.6
    /// Debug `-noreveal` (and `-notips`, the App Store screenshots): straight to the sand.
    static let off = SandfallApp.args.contains("-noreveal") || SandfallApp.args.contains("-notips")
    /// Levels played in this launch (a move made): no artwork when they restart.
    nonisolated(unsafe) static var seen = Set<Int>()
    /// Whether this level should open with its artwork.
    static func wanted(_ level: Int, still: Bool) -> Bool {
        let w = !still && !off && !seen.contains(level) && image(level) != nil
        debug = "wanted \(level) still=\(still) off=\(off) seen=\(seen.contains(level)) image=\(image(level) != nil) -> \(w)"
        return w
    }
    /// What the last decision was (UI test diagnostics, M8).
    nonisolated(unsafe) static var debug = "not asked"

    static func key(_ level: Int) -> String { let p = Game.place(of: level); return "\(p.world + 1)-\(p.index + 1)" }
    static func image(_ level: Int) -> UIImage? {
        guard let url = Bundle.main.url(forResource: key(level), withExtension: "webp", subdirectory: "Reveal") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    struct Credit: Decodable { let title: String; let artist: String?; let date: String?; let src: String?; let detail: Bool? }
    nonisolated(unsafe) private static var credits: [String: Credit]?
    static func credit(_ level: Int) -> (title: String, line: String)? {
        if credits == nil, let url = Bundle.main.url(forResource: "credits", withExtension: "json", subdirectory: "Reveal"),
           let d = try? Data(contentsOf: url) { credits = (try? JSONDecoder().decode([String: Credit].self, from: d)) ?? [:] }
        guard let c = credits?[key(level)] else { return nil }
        let museum = ["aic": "Art Institute of Chicago", "met": "The Metropolitan Museum of Art",
                      "cma": "Cleveland Museum of Art", "loc": "Library of Congress"][c.src ?? ""] ?? ""
        let who = [c.artist, c.date].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: ", ")
        let line = [who, museum].filter { !$0.isEmpty }.joined(separator: " · ") + (c.detail == true ? " (detail)" : "")
        return (c.title, line)
    }
}
