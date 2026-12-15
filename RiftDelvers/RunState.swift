import Foundation

enum GameMode { case adventure, genesis }

enum MentorGood: Int, CaseIterable {
    case vitality, armor, energy, insight
    var name: String { ["+2 Max HP", "+1 Max Armor", "+40 Max Energy", "Insight (random blessing)"][rawValue] }
    var basePrice: Int { [25, 30, 20, 45][rawValue] }
}

enum TrialKind: CaseIterable {
    case slayer, untouchable, elites, collector, speed
}

struct Trial {
    let kind: TrialKind
    let goal: Int
    var progress = 0
    var done = false
    var failed = false

    var text: String {
        switch kind {
        case .slayer: return "Trial: Slay \(goal) foes (\(min(progress, goal))/\(goal))"
        case .untouchable: return "Trial: Clear \(goal) rooms unhurt (\(min(progress, goal))/\(goal))"
        case .elites: return "Trial: Defeat \(goal) elites (\(min(progress, goal))/\(goal))"
        case .collector: return "Trial: Collect \(goal) gold (\(min(progress, goal))/\(goal))"
        case .speed: return "Trial: Reach the exit within \(goal)s"
        }
    }

    static func random(depth: Int) -> Trial {
        switch TrialKind.allCases.randomElement()! {
        case .slayer: return Trial(kind: .slayer, goal: 22 + depth * 2)
        case .untouchable: return Trial(kind: .untouchable, goal: 2)
        case .elites: return Trial(kind: .elites, goal: 2)
        case .collector: return Trial(kind: .collector, goal: 30 + depth * 3)
        case .speed: return Trial(kind: .speed, goal: 150 + depth * 4)
        }
    }
}

/// Everything that persists across floors within a single run.
final class RunState {
    let mode: GameMode
    let hero: HeroDef
    /// Set for the daily run: the UTC date (yyyymmdd) that seeds its dungeon (see Daily.swift).
    var daily: Int?
    /// The daily run's one counted attempt of the day; later daily runs that day are practice.
    var ranked = false
    /// Makes the whole dungeon repeatable (daily runs and seed codes); nil = a fresh random run.
    var seed: UInt64?
    /// Stacked hard modifiers chosen before the run (see Heat.swift); 0 = normal.
    var heat = 0
    var stage = 0
    var floor = 1
    /// One biome per realm tier for this run (see Biome.tiers).
    var biomePlan = Biome.plan()

    var maxHP: Int
    var hp: Int
    var maxArmor: Int
    var armor: Int
    var maxEnergy: Int
    var energy: Int
    var gold = 0
    var kills = 0
    var elites = 0
    var bossesKilled = 0
    var floorsCleared = 0
    var trialsDone = 0
    var playTime: TimeInterval = 0

    var weapons: [WeaponDef]
    var slot = 0
    var buffs: [BuffID] = []
    /// Gold picked up toward the next Blood Money heal.
    var bloodMoneyGold = 0

    // Genesis
    var mentorBuys = [0, 0, 0, 0]
    var skillLevel = 1
    var trial: Trial?

    init(mode: GameMode, hero: HeroDef) {
        self.mode = mode
        self.hero = hero
        maxHP = hero.hp; hp = hero.hp
        maxArmor = hero.armor; armor = hero.armor
        maxEnergy = hero.energy; energy = hero.energy
        weapons = [Weapons.get(hero.startWeapon)]
    }

    var weapon: WeaponDef { weapons[slot] }
    var depth: Int { stage * 5 + floor - 1 }
    var isBossFloor: Bool { stage == 3 || floor == 5 }
    var floorName: String { stage == 3 ? "4-1" : "\(stage + 1)-\(floor)" }
    /// Where the current stage takes place (theme, tiles, monsters, boss).
    var biome: Int { biomePlan[min(max(stage, 0), biomePlan.count - 1)] }
    var biomeName: String { Biome.name(biome) }
    var modeName: String {
        if daily != nil { return ranked ? "Daily" : "Daily practice" }
        if let seed { return "Seed \(SeedCode.string(seed))" }
        let name = mode == .genesis ? "Genesis" : "Adventure"
        return heat > 0 ? "\(name) · Heat \(heat)" : name
    }
    /// Normal runs post to the Adventure / Genesis boards; the daily posts only its ranked attempt.
    var countsOnLeaderboard: Bool { daily != nil ? ranked : seed == nil && !isRookie }
    /// Floors 1 and 3 of each realm open with a blessing; the boss floor gives one after the boss.
    var offersBlessingOnArrival: Bool { !isBossFloor && floor % 2 == 1 }
    var isFinalFloor: Bool { mode == .genesis ? stage == 3 : (stage == 2 && floor == 5) }
    var crit: Int { hero.crit + (has(.sharpshooter) ? 15 : 0) }
    var mentorUpgrades: Int { mentorBuys[0] + mentorBuys[1] + mentorBuys[2] }

    func has(_ b: BuffID) -> Bool { buffs.contains(b) }

    func mentorPrice(_ g: MentorGood) -> Int {
        Int(Double(g.basePrice) * pow(1.45, Double(mentorBuys[g.rawValue])))
    }

    func addBuff(_ b: BuffID) {
        buffs.append(b)
        switch b {
        case .vitality: maxHP += 2; hp += 2
        case .plating: maxArmor += 2; armor += 2
        case .reservoir: maxEnergy += 60; energy += 60
        default: break
        }
    }

    func advance() {
        floorsCleared += 1
        floor += 1
        if floor > 5 { stage += 1; floor = 1 }
    }

    /// Leaderboard score: how deep, how many foes, and (for a win) how fast; Heat multiplies it.
    func score(victory: Bool) -> Int {
        let base = floorsCleared * 100 + kills * 10 + elites * 25 + bossesKilled * 300 + trialsDone * 50
            + (victory ? 2000 + max(0, 3600 - Int(playTime)) : 0)
        return Int((Double(base) * Heat.multiplier(heat)).rounded())
    }

    /// Seeded runs use the full weapon pool (seals don't apply) and can be replayed on a known map, so
    /// only the daily's one ranked attempt pays: not seed codes, not daily practice.
    var paysGems: Bool { daily != nil ? ranked : seed == nil }

    func gems(victory: Bool) -> Int {
        guard paysGems else { return 0 }
        let base = kills / 4 + floorsCleared * 2 + bossesKilled * 10 + trialsDone * 4 + (victory ? (mode == .genesis ? 40 : 25) : 0)
        return Int((Double(base) * Heat.multiplier(heat)).rounded())
    }
}
