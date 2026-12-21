import SwiftUI

#if DEBUG
/// Debug only (`-stallLog`): notes every time the main thread is stuck for more than 0.2 s, and marks events
/// ("plaque", "next"), so a UI test can read where a fresh install waits (Dan, 2026-12-21: the first plaque and the
/// first Next felt stuck). Read through the hidden "stallReport" element.
final class StallWatch: @unchecked Sendable {
    static let shared = StallWatch()
    static let on = ProcessInfo.processInfo.arguments.contains("-stallLog")
    private let t0 = Date()
    private let lock = NSLock()
    private var lines: [String] = []

    func start() {
        guard Self.on else { return }
        mark("launch")
        Thread.detachNewThread { [self] in
            while true {
                let s = DispatchSemaphore(value: 0), a = Date()
                DispatchQueue.main.async { s.signal() }
                s.wait()
                let d = Date().timeIntervalSince(a)
                if d > 0.2 { add(String(format: "STALL %.2fs at %.1fs", d, a.timeIntervalSince(t0))) }
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
    }
    func mark(_ what: String) { guard Self.on else { return }; add(String(format: "%@ at %.1fs", what, Date().timeIntervalSince(t0))) }
    private func add(_ s: String) { lock.lock(); lines.append(s); lock.unlock() }
    var report: String { lock.lock(); defer { lock.unlock() }; return lines.joined(separator: "; ") }
}

/// The report, as an invisible element the UI test reads.
struct StallReport: View {
    var body: some View {
        if StallWatch.on {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                Text(StallWatch.shared.report).font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("stallReport").accessibilityLabel(StallWatch.shared.report)
            }
            .allowsHitTesting(false)
        }
    }
}
#endif
