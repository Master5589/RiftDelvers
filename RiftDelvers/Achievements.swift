import Foundation

/// Game Center achievements. Each must exist in App Store Connect with the id "rd.ach.<case name>".
/// Earned ones are also kept in Save, so ones earned while signed out are reported on the next sign-in.
enum Achievement: String, CaseIterable {
    case adventureWin, genesisWin, firstBoss, realm3, slayer1000, allHeroes
    case dailyRanked, dailyStreak7, heat3, heat5, codex30, codexAll, speedWin, trials10

    var id: String { "rd.ach." + rawValue }

    var title: String {
        switch self {
        case .adventureWin: return "Rift Closer"
        case .genesisWin: return "Genesis Complete"
        case .firstBoss: return "Giant Slayer"
        case .realm3: return "Deep Delver"
        case .slayer1000: return "Thousand Foes"
        case .allHeroes: return "Full Roster"
        case .dailyRanked: return "Daily Delver"
        case .dailyStreak7: return "Week of Rifts"
        case .heat3: return "Feeling the Heat"
        case .heat5: return "Inferno"
        case .codex30: return "Collector"
        case .codexAll: return "Armory Complete"
        case .speedWin: return "Rift Runner"
        case .trials10: return "Tried and True"
        }
    }

    /// What it takes, as shown in App Store Connect.
    var goal: String {
        switch self {
        case .adventureWin: return "Win an Adventure run."
        case .genesisWin: return "Win a Genesis run."
        case .firstBoss: return "Defeat a boss."
        case .realm3: return "Reach the third realm."
        case .slayer1000: return "Slay 1,000 foes."
        case .allHeroes: return "Unlock every hero."
        case .dailyRanked: return "Finish a ranked daily run."
        case .dailyStreak7: return "Finish the ranked daily run 7 days in a row."
        case .heat3: return "Win at Heat 3 or higher."
        case .heat5: return "Win at Heat 5."
        case .codex30: return "Discover 30 weapons."
        case .codexAll: return "Discover every weapon."
        case .speedWin: return "Win a run in under 25 minutes."
        case .trials10: return "Complete 10 Genesis trials."
        }
    }

    /// Whether it is earned, from saved progress and (at the end of a run) that run.
    func isMet(run s: RunState?, victory: Bool) -> Bool {
        let won = victory && s != nil
        switch self {
        case .adventureWin: return Save.victories > 0
        case .genesisWin: return Save.genesisVictories > 0
        case .firstBoss: return (s?.bossesKilled ?? 0) > 0
        case .realm3: return Save.bestDepth >= 10
        case .slayer1000: return Save.totalKills >= 1000
        case .allHeroes: return Set(HeroDef.all.map(\.id)).isSubset(of: Save.unlocked)
        case .dailyRanked: return Save.dailyStreak >= 1
        case .dailyStreak7: return Save.dailyStreak >= 7
        case .heat3: return won && s!.heat >= 3
        case .heat5: return won && s!.heat >= 5
        case .codex30: return Save.discovered.count >= 30
        case .codexAll: return Save.discovered.count >= Weapons.all.count
        case .speedWin: return won && s!.playTime < 25 * 60
        case .trials10: return Save.totalTrials >= 10
        }
    }

    /// Marks newly met achievements as earned, reports them, and returns them.
    @discardableResult
    static func check(run s: RunState? = nil, victory: Bool = false) -> [Achievement] {
        let earned = Save.achievements
        let new = allCases.filter { !earned.contains($0.id) && $0.isMet(run: s, victory: victory) }
        guard !new.isEmpty else { return [] }
        Save.achievements = earned.union(new.map(\.id))
        GameCenter.report(new.map(\.id), banner: true)
        return new
    }
}
