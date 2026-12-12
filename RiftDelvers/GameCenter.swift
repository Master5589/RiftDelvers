import GameKit
import UIKit

/// Game Center sign-in, leaderboards and achievements (see Achievements.swift). Friends are told
/// automatically when they are beaten, and challenges are built on these leaderboards in App Store
/// Connect, so the game only submits scores.
///
/// The leaderboards must exist in App Store Connect with these IDs:
///   rd.daily      recurring, resets every 24 h at 00:00 UTC, best score (the daily seeded run)
///   rd.adventure  classic, best score
///   rd.genesis    classic, best score
enum GameCenter {
    static let daily = "rd.daily"
    static let adventure = "rd.adventure"
    static let genesis = "rd.genesis"

    /// Posted when the signed-in state changes, so menus can show or hide the leaderboard button.
    static let changed = Notification.Name("GameCenterChanged")

    static var isSignedIn: Bool { GKLocalPlayer.local.isAuthenticated }

    /// Game Center's own sign-in sheet, held until the player is on a menu rather than mid-fight.
    private static var pendingSignIn: UIViewController?

    static func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { vc, error in
            if let error { print("Game Center: \(error.localizedDescription)") }
            pendingSignIn = vc
            // achievements earned while signed out (or on another device) are reported now
            if isSignedIn { report(Array(Save.achievements), banner: false) }
            NotificationCenter.default.post(name: changed, object: nil)
        }
    }

    /// Called by menus: shows Game Center's sign-in sheet if it asked for one.
    static func presentPendingSignIn() {
        guard let vc = pendingSignIn, let root = rootController, root.presentedViewController == nil else { return }
        pendingSignIn = nil
        root.present(vc, animated: true)
    }

    static func submit(_ score: Int, to ids: [String]) {
        guard isSignedIn, score > 0, !ids.isEmpty else { return }
        GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: ids) { error in
            if let error { print("Game Center submit failed: \(error.localizedDescription)") }
        }
    }

    static func report(_ ids: [String], banner: Bool) {
        guard isSignedIn, !ids.isEmpty else { return }
        let list = ids.map { id -> GKAchievement in
            let a = GKAchievement(identifier: id)
            a.percentComplete = 100
            a.showsCompletionBanner = banner
            return a
        }
        GKAchievement.report(list) { error in
            if let error { print("Game Center achievements failed: \(error.localizedDescription)") }
        }
    }

    static func showLeaderboards(_ id: String? = nil) {
        guard isSignedIn, let root = rootController, root.presentedViewController == nil else { return }
        let vc = id.map { GKGameCenterViewController(leaderboardID: $0, playerScope: .global, timeScope: .today) }
            ?? GKGameCenterViewController(state: .dashboard)
        vc.gameCenterDelegate = Dismisser.shared
        root.present(vc, animated: true)
    }

    private static var rootController: UIViewController? {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }.first
    }

    private final class Dismisser: NSObject, GKGameCenterControllerDelegate {
        static let shared = Dismisser()
        func gameCenterViewControllerDidFinish(_ vc: GKGameCenterViewController) { vc.dismiss(animated: true) }
    }
}
