import Foundation

/// Every loot and boss roll of a floor, kept out of the scene so seeded runs (daily, seed codes) can be
/// tested: on a seeded run each one depends only on the seed, the floor and where it happens.
struct Drops: Equatable {
    var coins = 0
    var energy = 0
    var health = 0
}

extension RunState {
    var boss: BossDef {
        var g = rng(7)
        return Enemies.boss(biome: biome, using: &g)
    }

    /// 30% of cleared combat rooms leave a reward chest.
    func rewardChest(room: Int) -> Bool {
        var g = rng(8, room)
        return Double.random(in: 0..<1, using: &g) < 0.3 * dailyRule.chestBoost
    }

    func rewardChestDrops(room: Int) -> Drops {
        var g = rng(9, room)
        return Drops(coins: Int((Double(Int.random(in: 4...8, using: &g)) * dailyRule.goldBoost).rounded()), energy: Int.random(in: 3...6, using: &g),
                     health: Double.random(in: 0..<1, using: &g) < 0.3 ? 1 : 0)
    }

    /// `roll` is drawn when the foe spawns (from its wave's seeded generator), so the drop doesn't depend
    /// on the order the player kills things in.
    func enemyDrops(roll: UInt64, elite: Bool) -> Drops {
        var g = SeededRNG(seed: roll)
        var coins = Int.random(in: 0...2, using: &g) + (elite ? 3 : 0)
        if has(.fortune) { coins = Int((Double(coins) * 1.5).rounded(.up)) }
        if mode == .genesis { coins += 1 }
        coins = Int((Double(coins) * dailyRule.goldBoost).rounded())
        let energy = Int.random(in: 1...3, using: &g)
        let health = Double.random(in: 0..<1, using: &g) < (elite ? 0.2 : 0.025) || (elite && has(.transfusion)) ? 1 : 0
        return Drops(coins: coins, energy: energy, health: health)
    }

    /// What a broken crate drops: nothing 70% of the time.
    func crateDrop(tile: Int) -> (coin: Bool, value: Int)? {
        var g = rng(10, tile)
        guard Double.random(in: 0..<1, using: &g) < 0.3 else { return nil }
        let coin = Bool.random(using: &g)
        return (coin, Bool.random(using: &g) ? 1 : 3)
    }
}
