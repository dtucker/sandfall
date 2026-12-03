import SwiftUI
import UIKit
import WidgetKit

/// N14: what the Home Screen widget shows, shared by the app (which writes it on every win) and the widget (which
/// reads it). The app and the widget see the same folder through an App Group. Builds without the App Group
/// entitlement (Debug with Dan's free Personal Team) have no folder: the app writes nothing and the widget shows
/// its empty state.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    var level: Int
    /// "Bauhaus Sandbox", "World 3 · Level 12", the picture's name.
    var world: String, place: String, name: String
    var worldDone: Int, worldTotal: Int, pictures: Int, total: Int
    /// The world's colours, 0xAARRGGBB: page, words, quieter words, accent.
    var page: UInt32, ink: UInt32, muted: UInt32, accent: UInt32
    var dark: Bool

    static let sample = WidgetSnapshot(level: 14, world: "Backyard Sandbox", place: "World 1 · Level 15", name: "Garden Gnome",
                                       worldDone: 15, worldTotal: 71, pictures: 15, total: 2556,
                                       page: 0xFFF4F1EA, ink: 0xFF1D1B18, muted: 0xFF6B655C, accent: 0xFFD94F30, dark: false)
}

enum WidgetFeed {
    static let group = "group.com.tucker.sandfall"
    static let kind = "SandfallWidget"
    static var folder: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) }

    /// Keeps the latest finished picture (a PNG, one pixel a grain) and the progress next to it. False when this
    /// build has no App Group.
    @discardableResult
    static func save(_ s: WidgetSnapshot, png: Data) -> Bool {
        guard let dir = folder, let json = try? JSONEncoder().encode(s) else { return false }
        do {
            try png.write(to: dir.appendingPathComponent("latest.png"), options: .atomic)
            try json.write(to: dir.appendingPathComponent("latest.json"), options: .atomic)
        } catch { return false }
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
        return true
    }

    static func load() -> (WidgetSnapshot, UIImage)? {
        guard let dir = folder,
              let json = try? Data(contentsOf: dir.appendingPathComponent("latest.json")),
              let s = try? JSONDecoder().decode(WidgetSnapshot.self, from: json),
              let img = UIImage(contentsOfFile: dir.appendingPathComponent("latest.png").path) else { return nil }
        return (s, img)
    }

    /// Tapping the widget opens that picture's world in the app.
    static func link(_ level: Int) -> URL { URL(string: "sandfall://level/\(level)")! }
    static func level(from url: URL) -> Int? {
        guard url.scheme == "sandfall", url.host == "level" else { return nil }
        return Int(url.lastPathComponent)
    }
}

extension UIColor {
    convenience init(argb v: UInt32) {
        self.init(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255,
                  alpha: CGFloat(v >> 24 & 255) / 255)
    }
}
extension Color {
    init(argb v: UInt32) { self.init(uiColor: UIColor(argb: v)) }
}

/// The widget's face, for every size. `inWidget` false draws its own background, so the app's tests can render it
/// to a PNG (outside a widget, `containerBackground` draws nothing).
struct SandfallWidgetContent: View {
    let snapshot: WidgetSnapshot?
    let picture: UIImage?
    let family: WidgetFamily
    var inWidget = true

    var body: some View {
        let page = snapshot.map { Color(argb: $0.page) } ?? Color(red: 0.957, green: 0.945, blue: 0.918)
        Group {
            if let s = snapshot, let picture { filled(s, picture) } else { empty }
        }
        .modifier(Backed(page: page, inWidget: inWidget))
        .environment(\.colorScheme, snapshot?.dark == true ? .dark : .light)
    }

    // MARK: - with a picture

    @ViewBuilder
    private func filled(_ s: WidgetSnapshot, _ img: UIImage) -> some View {
        let ink = Color(argb: s.ink), muted = Color(argb: s.muted), accent = Color(argb: s.accent)
        switch family {
        case .systemSmall:
            VStack(alignment: .leading, spacing: 6) {
                frame(img, s).frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(s.name).font(.system(.caption, design: .serif).weight(.semibold)).foregroundStyle(ink).lineLimit(1)
            }
        case .systemMedium:
            HStack(spacing: 14) {
                frame(img, s).aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 3) {
                    Text("SANDFALL").font(.system(size: 10, weight: .bold)).tracking(1.5).foregroundStyle(accent)
                    Text(s.name).font(.system(.headline, design: .serif)).foregroundStyle(ink).lineLimit(2)
                    Text(s.world).font(.caption).foregroundStyle(muted).lineLimit(1)
                    Spacer(minLength: 4)
                    progress(s, accent: accent, muted: muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        default:
            VStack(alignment: .leading, spacing: 10) {
                frame(img, s).frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.name).font(.system(.title3, design: .serif).weight(.semibold)).foregroundStyle(ink).lineLimit(1)
                        Text(s.world).font(.caption).foregroundStyle(muted).lineLimit(1)
                    }
                    Spacer()
                    Text("\(s.pictures) pictures").font(.caption.monospacedDigit()).foregroundStyle(muted)
                }
                progress(s, accent: accent, muted: muted, words: false)
            }
        }
    }

    /// The picture as the gallery hangs it: crisp grains, a thin frame.
    private func frame(_ img: UIImage, _ s: WidgetSnapshot) -> some View {
        Image(uiImage: img).resizable().interpolation(.none)
            .widgetAccentedRenderingMode(.fullColor)
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(argb: s.ink).opacity(0.18), lineWidth: 1))
            .accessibilityLabel(s.name)
    }

    private func progress(_ s: WidgetSnapshot, accent: Color, muted: Color, words: Bool = true) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(muted.opacity(0.22))
                    Capsule().fill(accent).frame(width: g.size.width * Double(s.worldDone) / Double(max(1, s.worldTotal)))
                        .widgetAccentable()
                }
            }
            .frame(height: 5)
            if words {
                Text("\(s.worldDone) of \(s.worldTotal) in this world").font(.caption2.monospacedDigit()).foregroundStyle(muted)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(s.worldDone) of \(s.worldTotal) pictures finished in \(s.world)")
    }

    // MARK: - nothing finished yet (or a build without the App Group)

    private var empty: some View {
        VStack(spacing: 8) {
            Image(systemName: "hourglass.bottomhalf.filled").font(.system(size: family == .systemSmall ? 28 : 34))
                .foregroundStyle(Color(red: 0.85, green: 0.31, blue: 0.19))
            Text("Finish a picture and it hangs here.")
                .font(.system(.footnote, design: .serif)).multilineTextAlignment(.center)
                .foregroundStyle(Color(red: 0.36, green: 0.34, blue: 0.31))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct Backed: ViewModifier {
    let page: Color, inWidget: Bool
    func body(content: Content) -> some View {
        if inWidget { content.containerBackground(page, for: .widget) }
        else { content.padding(16).background(page) }
    }
}
