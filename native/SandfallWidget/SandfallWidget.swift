import SwiftUI
import WidgetKit

/// N14: the Home Screen widget. Shows the latest finished picture with its name and how far along its world is;
/// the app writes both on every win (`WidgetFeed`). Nothing moves and nothing nags: it changes only when a picture
/// is finished.
struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let picture: UIImage?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, snapshot: nil, picture: nil) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(current()) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        // the app reloads the timeline when a picture is finished; no polling
        completion(Timeline(entries: [current()], policy: .never))
    }
    private func current() -> Entry {
        let latest = WidgetFeed.load()
        return Entry(date: .now, snapshot: latest?.0, picture: latest?.1)
    }
}

struct SandfallWidgetView: View {
    var entry: Entry
    @Environment(\.widgetFamily) private var family
    var body: some View {
        SandfallWidgetContent(snapshot: entry.snapshot, picture: entry.picture, family: family)
            .widgetURL(entry.snapshot.map { WidgetFeed.link($0.level) })
    }
}

@main
struct SandfallWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetFeed.kind, provider: Provider()) { SandfallWidgetView(entry: $0) }
            .configurationDisplayName("Latest picture")
            .description("The last picture you finished, and how far along its world you are.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
