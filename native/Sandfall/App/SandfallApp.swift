import SwiftUI
import SandfallKit

@main
struct SandfallApp: App {
    /// `-board <level>` opens that level's board (N6 screenshots); otherwise the placeholder home screen.
    static let boardLevel: Int? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-board"), i + 1 < a.count, let n = Int(a[i + 1]),
              (0..<Game.levelCount).contains(n) else { return nil }
        return n
    }()

    var body: some Scene {
        WindowGroup {
            if let n = Self.boardLevel {
                BoardPreviewScreen(scene: BoardScene(level: n))
            } else {
                HomeView()
            }
        }
    }
}
