import GameKit
import SandfallKit
import UIKit

/// Game Center (from the wrapper app): signs the player in quietly, reports the achievements and the "pictures
/// finished" leaderboard after each level, and shows the Game Center screen from Settings. The IDs must match
/// App Store Connect (ios-wrapper/README.md); until they exist there, reporting does nothing.
///
/// Every build on a real device signs in (Dan's paid team has the entitlement in every build since N18). The
/// simulator leaves it off: it has no Game Center account, and a sign-in sheet would sit over the UI tests.
@MainActor
final class GameCenter: NSObject, GKGameCenterControllerDelegate {
    static let shared = GameCenter()

    static let leaderboard = "sandfall.pictures"
    /// (achievement ID, what it counts, how many it takes)
    static let goals: [(id: String, counts: String, target: Int)] = [
        ("sandfall.pictures.1", "pictures", 1),
        ("sandfall.pictures.25", "pictures", 25),
        ("sandfall.pictures.100", "pictures", 100),
        ("sandfall.pictures.500", "pictures", 500),
        ("sandfall.pictures.1000", "pictures", 1000),
        ("sandfall.pictures.all", "pictures", Game.levelCount),
        ("sandfall.worlds.1", "worlds", 1),
        ("sandfall.worlds.5", "worlds", 5),
        ("sandfall.worlds.12", "worlds", 12),
        ("sandfall.worlds.all", "worlds", Game.worldCount),
    ]

    /// Game Center is on for this build: every build on a device, never in the simulator.
    static var available: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        true
        #endif
    }

    private(set) var signedIn = false
    private var lastReported = (pictures: -1, worlds: -1)
    /// Totals waiting for the sign-in to finish.
    private var pending: (pictures: Int, worlds: Int)?

    /// Signs in quietly; Apple's sign-in sheet shows only the first time, if the player isn't signed in yet.
    func signIn() {
        guard Self.available else { return }
        GKLocalPlayer.local.authenticateHandler = { [weak self] sheet, _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                if let sheet { Self.top?.present(sheet, animated: true) }
                self.signedIn = GKLocalPlayer.local.isAuthenticated
                if self.signedIn, let p = self.pending { self.pending = nil; self.report(pictures: p.pictures, worlds: p.worlds) }
            }
        }
    }

    /// Reports progress (pictures finished, worlds finished): leaderboard score and every achievement's share.
    func report(pictures: Int, worlds: Int) {
        guard Self.available else { return }
        guard GKLocalPlayer.local.isAuthenticated else { pending = (pictures, worlds); return }
        guard pictures != lastReported.pictures || worlds != lastReported.worlds else { return }
        lastReported = (pictures, worlds)
        GKLeaderboard.submitScore(pictures, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [Self.leaderboard]) { _ in }
        let achievements = Self.goals.map { goal -> GKAchievement in
            let have = goal.counts == "pictures" ? pictures : worlds
            let a = GKAchievement(identifier: goal.id)
            a.percentComplete = min(100, Double(have) / Double(goal.target) * 100)
            a.showsCompletionBanner = true
            return a
        }
        GKAchievement.report(achievements) { _ in }
    }

    func showDashboard() {
        guard Self.available else { return }
        guard GKLocalPlayer.local.isAuthenticated else { signIn(); return }
        let screen = GKGameCenterViewController(state: .achievements)
        screen.gameCenterDelegate = self
        Self.top?.present(screen, animated: true)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ controller: GKGameCenterViewController) {
        Task { @MainActor in controller.dismiss(animated: true) }
    }

    /// The view controller on top, to present Apple's screens from (SwiftUI has no handle for them).
    private static var top: UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var vc = scene?.keyWindow?.rootViewController
        while let p = vc?.presentedViewController { vc = p }
        return vc
    }
}
