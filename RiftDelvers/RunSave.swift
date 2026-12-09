import Foundation

/// The run in progress, saved as it enters each floor. If iOS closes the app, the next launch
/// resumes from the start of that floor instead of losing the run (and the gems it would earn).
enum RunSave {
    private static let key = "run"

    private struct Snapshot: Codable {
        var genesis: Bool
        var daily: Int?
        var hero: String
        var stage, floor: Int
        var biomePlan: [Int]
        var maxHP, hp, maxArmor, armor, maxEnergy, energy: Int
        var gold, kills, elites, bossesKilled, floorsCleared, trialsDone: Int
        var playTime: TimeInterval
        var weapons: [String]
        var slot: Int
        var buffs: [String]
        var mentorBuys: [Int]
        var skillLevel: Int
    }

    static func store(_ s: RunState) {
        let snap = Snapshot(genesis: s.mode == .genesis, daily: s.daily, hero: s.hero.id, stage: s.stage, floor: s.floor, biomePlan: s.biomePlan,
                            maxHP: s.maxHP, hp: s.hp, maxArmor: s.maxArmor, armor: s.armor, maxEnergy: s.maxEnergy, energy: s.energy,
                            gold: s.gold, kills: s.kills, elites: s.elites, bossesKilled: s.bossesKilled,
                            floorsCleared: s.floorsCleared, trialsDone: s.trialsDone, playTime: s.playTime,
                            weapons: s.weapons.map(\.id), slot: s.slot, buffs: s.buffs.map(\.rawValue),
                            mentorBuys: s.mentorBuys, skillLevel: s.skillLevel)
        if let data = try? JSONEncoder().encode(snap) { UserDefaults.standard.set(data, forKey: key) }
    }

    static func load() -> RunState? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data), !snap.weapons.isEmpty else { return nil }
        let s = RunState(mode: snap.genesis ? .genesis : .adventure, hero: HeroDef.get(snap.hero))
        s.daily = snap.daily
        s.stage = snap.stage; s.floor = snap.floor; s.biomePlan = snap.biomePlan
        s.maxHP = snap.maxHP; s.hp = snap.hp
        s.maxArmor = snap.maxArmor; s.armor = snap.armor
        s.maxEnergy = snap.maxEnergy; s.energy = snap.energy
        s.gold = snap.gold; s.kills = snap.kills; s.elites = snap.elites; s.bossesKilled = snap.bossesKilled
        s.floorsCleared = snap.floorsCleared; s.trialsDone = snap.trialsDone; s.playTime = snap.playTime
        s.weapons = snap.weapons.map(Weapons.get)
        s.slot = min(max(0, snap.slot), s.weapons.count - 1)
        s.buffs = snap.buffs.compactMap(BuffID.init(rawValue:))
        s.mentorBuys = snap.mentorBuys
        s.skillLevel = snap.skillLevel
        return s
    }

    static func clear() { UserDefaults.standard.removeObject(forKey: key) }
}
