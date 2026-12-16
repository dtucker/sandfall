import SandfallKit
import SwiftUI
import UIKit

/// M8 (Dan, Dec 2026): before a level, the real museum artwork shows where the picture will be, with its credit,
/// then softens into the sand version and play begins. Tap to skip. Shown the first time a level opens in each
/// launch (a restart goes straight to the sand). Images: Resources/Reveal/<world>-<index>.webp (1-based, 384 px),
/// credits: Resources/Reveal/credits.json.
struct ArtworkReveal: View {
    let level: Int, side: Double, theme: WorldTheme

    @State private var phase = 0   // 0 artwork, 1 blending into sand, 2 gone
    @State private var shown = false

    var body: some View {
        if phase < 2, let art = Self.image(level) {
            ZStack(alignment: .bottomLeading) {
                Image(uiImage: art).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                    .frame(width: side, height: side).clipped()
                    .blur(radius: phase == 1 ? side / 40 : 0)
                if let c = Self.credit(level) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.title).font(theme.body(weight: 700, size: 13)).lineLimit(2)
                        Text(c.line).font(theme.body(weight: 400, size: 11)).lineLimit(2)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
                    .padding(8)
                    .opacity(phase == 0 ? 1 : 0)
                }
            }
            .frame(width: side, height: side)
            .opacity(phase == 0 ? (shown ? 1 : 0) : 0)
            .contentShape(Rectangle())
            .onTapGesture { skip() }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Self.credit(level).map { "\($0.title). \($0.line)" } ?? "Artwork")
            .accessibilityHint("Tap to start")
            .accessibilityIdentifier("reveal")
            .task {
                Self.debug += " | task"
                withAnimation(.easeOut(duration: 0.35)) { shown = true }
                try? await Task.sleep(for: .seconds(Self.hold))
                guard phase == 0 else { return }
                withAnimation(.easeInOut(duration: 1.1)) { phase = 1 }
                try? await Task.sleep(for: .seconds(1.1))
                phase = 2
            }
        }
    }

    private func skip() { withAnimation(.easeInOut(duration: 0.35)) { phase = 1 }; Task { try? await Task.sleep(for: .seconds(0.35)); phase = 2 } }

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
