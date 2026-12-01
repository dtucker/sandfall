import GameKit
import UIKit

/// Game Center: signs the player in quietly, reports achievements and the "pictures finished"
/// leaderboard after each level, and shows the Game Center screen from Settings.
/// The IDs below must match the achievements and leaderboard set up in App Store Connect
/// (see README). Until they exist there, reporting just does nothing.
@MainActor
final class GameCenter: NSObject, GKGameCenterControllerDelegate {
    weak var presenter: UIViewController?

    static let leaderboard = "sandfall.pictures"
    /// (achievement ID, what it counts, how many it takes)
    static let goals: [(id: String, counts: String, target: Int)] = [
        ("sandfall.pictures.1", "pictures", 1),
        ("sandfall.pictures.25", "pictures", 25),
        ("sandfall.pictures.100", "pictures", 100),
        ("sandfall.pictures.500", "pictures", 500),
        ("sandfall.pictures.1000", "pictures", 1000),
        ("sandfall.pictures.all", "pictures", 2556),
        ("sandfall.worlds.1", "worlds", 1),
        ("sandfall.worlds.5", "worlds", 5),
        ("sandfall.worlds.12", "worlds", 12),
        ("sandfall.worlds.all", "worlds", 36),
    ]

    private var lastReported = (pictures: -1, worlds: -1)

    func signIn() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] signInScreen, _ in
            MainActor.assumeIsolated {
                // Only shown the first time, if the player isn't signed in to Game Center yet.
                if let signInScreen { self?.presenter?.present(signInScreen, animated: true) }
            }
        }
    }

    func report(pictures: Int, worlds: Int) {
        guard GKLocalPlayer.local.isAuthenticated,
              pictures != lastReported.pictures || worlds != lastReported.worlds else { return }
        lastReported = (pictures, worlds)
        GKLeaderboard.submitScore(pictures, context: 0, player: GKLocalPlayer.local,
                                  leaderboardIDs: [Self.leaderboard]) { _ in }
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
        guard GKLocalPlayer.local.isAuthenticated else { signIn(); return }
        let screen = GKGameCenterViewController(state: .achievements)
        screen.gameCenterDelegate = self
        presenter?.present(screen, animated: true)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in gameCenterViewController.dismiss(animated: true) }
    }
}
