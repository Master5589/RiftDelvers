import Foundation

/// Heat: hard modifiers unlocked by winning. Each level adds the next modifier on top of the ones
/// before it and multiplies the score (and gems) by another 0.2. Winning at a level unlocks the next.
/// The daily run and seed runs are always played at Heat 0, so everyone faces the same dungeon.
enum Heat {
    static let max = 5
    static let modifiers = ["Foes move 15% faster", "Enemy shots fly 20% faster", "Foes have 25% more HP",
                            "Armor recharges half as fast", "Elites are 2.5x as common"]

    static func multiplier(_ heat: Int) -> Double { 1 + 0.2 * Double(heat) }

    /// The Heat to start a normal run at: the player's choice, within what they have unlocked.
    static var selected: Int { min(Save.heat, Save.heatMax) }

    /// A win unlocks the next level (only on normal runs, where the player chose the Heat).
    static func recordWin(_ s: RunState) {
        guard s.daily == nil, s.seed == nil else { return }
        Save.heatMax = Swift.max(Save.heatMax, Swift.min(max, s.heat + 1))
    }
}

extension RunState {
    var foeSpeed: CGFloat { (heat >= 1 ? 1.15 : 1) * dailyRule.speedBoost }
    var foeShotSpeed: CGFloat { heat >= 2 ? 1.2 : 1 }
    var foeHP: Double { (heat >= 3 ? 1.25 : 1) * (isRookieRealm ? 0.8 : 1) }
    /// A player's first few Adventure runs face a gentler first realm, so the first run usually reaches
    /// the first boss. Normal runs at Heat 0 only: seeded runs stay the same for everyone. Those runs
    /// aren't posted to the leaderboard. (Save.runs only changes as a run ends, so this holds all run.)
    var isRookie: Bool { mode == .adventure && seed == nil && heat == 0 && Save.runs < 3 && Save.victories == 0 }
    var isRookieRealm: Bool { isRookie && stage == 0 }
    /// How many times longer armor takes to start recharging and to gain each point.
    var armorRegenSlowdown: Double { heat >= 4 ? 2 : 1 }
    var eliteBoost: Double { heat >= 5 ? 2.5 : 1 }
}
