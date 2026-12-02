import WidgetKit
import SwiftUI

// N1 placeholder so the target, signing and embedding are in place. N14 makes it show the latest finished picture.
struct Entry: TimelineEntry { let date: Date }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry(date: .now)], policy: .never))
    }
}

struct SandfallWidgetView: View {
    var entry: Entry
    var body: some View {
        Text("Sandfall")
            .font(.system(.headline, design: .serif))
            .containerBackground(Color(red: 0.957, green: 0.945, blue: 0.918), for: .widget)
    }
}

@main
struct SandfallWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SandfallWidget", provider: Provider()) { SandfallWidgetView(entry: $0) }
            .configurationDisplayName("Sandfall")
            .description("Your latest picture.")
            .supportedFamilies([.systemSmall])
    }
}
