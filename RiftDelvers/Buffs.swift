import UIKit

enum BuffID: String, CaseIterable {
    case vitality, plating, reservoir, sharpshooter, rapidFire, swiftness, ricochet, piercing, multishot
    case powerShot, volatile, bloodthirst, magnet, fortune, secondWind, deflector, burnRounds, frostRounds
    case bigBullets, thrift, quickRecharge, focus
    // added with schools
    case kindling, firestarter, shatter, coldSnap, bloodPact, transfusion, feast, overclock
    // combos: offered only once the run holds a blessing from each of their two schools
    case thermalShock, wildfire, cryoCore, adrenaline, bloodMoney
    case cauterize, emberEngine, blizzard, coldBlood, dynamo
}

/// Blessings come in five schools. Holding two from each of two schools unlocks that pair's combo (every
/// pair has one), so a run rewards building toward a pairing instead of grabbing whatever is strongest.
enum School: Int, CaseIterable {
    case fire, frost, storm, blood, clockwork

    var name: String { ["Fire", "Frost", "Storm", "Blood", "Clockwork"][rawValue] }
    var color: UInt32 { [0xff7a2a, 0x8fe8ff, 0xffe066, 0xe0384a, 0xc0a070][rawValue] }
}

struct BuffDef {
    let id: BuffID
    let name: String
    let desc: String
    let color: UInt32
    let school: School
    /// Set for combos: the second school needed (`school` is the first).
    var comboWith: School? = nil

    var isCombo: Bool { comboWith != nil }
    var tag: String { comboWith.map { "\(school.name) + \($0.name) combo" } ?? school.name }
}

enum Buffs {
    static let all: [BuffDef] = [
        // Fire: raw damage and burning
        BuffDef(id: .powerShot, name: "Power Shot", desc: "+20% damage with all weapons.", color: 0xff5a3a, school: .fire),
        BuffDef(id: .burnRounds, name: "Burning Rounds", desc: "20% chance for bullets to ignite.", color: 0xff8a2a, school: .fire),
        BuffDef(id: .volatile, name: "Volatile", desc: "Slain enemies explode, hurting others.", color: 0xff6a2a, school: .fire),
        BuffDef(id: .bigBullets, name: "Heavy Caliber", desc: "Bullets are 50% larger.", color: 0xd8b08a, school: .fire),
        BuffDef(id: .kindling, name: "Kindling", desc: "Burning foes take 30% more damage.", color: 0xffa04a, school: .fire),
        BuffDef(id: .firestarter, name: "Firestarter", desc: "Your skill sets nearby foes on fire.", color: 0xff7a3a, school: .fire),
        // Frost: control and defence
        BuffDef(id: .frostRounds, name: "Frost Rounds", desc: "20% chance for bullets to chill.", color: 0x8fe8ff, school: .frost),
        BuffDef(id: .plating, name: "Plating", desc: "+2 max armor.", color: 0xa9b0c0, school: .frost),
        BuffDef(id: .quickRecharge, name: "Quick Recharge", desc: "Armor regenerates twice as fast.", color: 0xa9c0d0, school: .frost),
        BuffDef(id: .deflector, name: "Deflector", desc: "Melee attacks reflect bullets at enemies.", color: 0x8fd8ff, school: .frost),
        BuffDef(id: .shatter, name: "Shatter", desc: "Chilled foes take 30% more damage.", color: 0xb0f0ff, school: .frost),
        BuffDef(id: .coldSnap, name: "Cold Snap", desc: "Getting hit chills every foe near you.", color: 0x7ad8ff, school: .frost),
        // Storm: speed and more projectiles
        BuffDef(id: .swiftness, name: "Swiftness", desc: "+15% movement speed.", color: 0x7ef0c0, school: .storm),
        BuffDef(id: .rapidFire, name: "Rapid Fire", desc: "Weapons attack 15% faster.", color: 0xff9a3a, school: .storm),
        BuffDef(id: .ricochet, name: "Ricochet", desc: "Bullets bounce off walls once more.", color: 0xffb04a, school: .storm),
        BuffDef(id: .piercing, name: "Piercing", desc: "Bullets pierce one extra enemy.", color: 0xd0d0e0, school: .storm),
        BuffDef(id: .multishot, name: "Multishot", desc: "Bullet and rocket weapons fire one extra shot.", color: 0xff7af0, school: .storm),
        BuffDef(id: .sharpshooter, name: "Sharpshooter", desc: "+15% critical chance.", color: 0xffe066, school: .storm),
        // Blood: health, paid for in risk
        BuffDef(id: .vitality, name: "Vitality", desc: "+2 max HP and heal 2.", color: 0xe0384a, school: .blood),
        BuffDef(id: .bloodthirst, name: "Bloodthirst", desc: "5% chance to heal 1 HP on kill.", color: 0xb0203a, school: .blood),
        BuffDef(id: .secondWind, name: "Second Wind", desc: "Heal 2 HP at the start of every floor.", color: 0x6ee06e, school: .blood),
        BuffDef(id: .bloodPact, name: "Blood Pact", desc: "+30% damage while at half HP or less.", color: 0xc0203a, school: .blood),
        BuffDef(id: .transfusion, name: "Transfusion", desc: "Elites always drop a heart.", color: 0xff5a6a, school: .blood),
        BuffDef(id: .feast, name: "Feast", desc: "Clearing a room heals 1 HP.", color: 0xd04a5a, school: .blood),
        // Clockwork: energy, skills and loot
        BuffDef(id: .reservoir, name: "Reservoir", desc: "+60 max energy.", color: 0x4fa8ff, school: .clockwork),
        BuffDef(id: .thrift, name: "Thrift", desc: "25% chance for attacks to cost no energy.", color: 0x5ae0ff, school: .clockwork),
        BuffDef(id: .focus, name: "Focus", desc: "Skill cooldown reduced by 25%.", color: 0xc77dff, school: .clockwork),
        BuffDef(id: .magnet, name: "Magnet", desc: "Pick up loot from much farther away.", color: 0xc0c0ff, school: .clockwork),
        BuffDef(id: .fortune, name: "Fortune", desc: "Enemies drop 50% more gold.", color: 0xf5c542, school: .clockwork),
        BuffDef(id: .overclock, name: "Overclock", desc: "Energy pickups restore 50% more.", color: 0x6ab0ff, school: .clockwork),
        // Combos
        BuffDef(id: .thermalShock, name: "Thermal Shock", desc: "Bullets may ignite or chill. Foes both burning and chilled take double damage.",
                color: 0xff9ad0, school: .fire, comboWith: .frost),
        BuffDef(id: .wildfire, name: "Wildfire", desc: "Slain foes burst into flame, igniting everything nearby.",
                color: 0xffc04a, school: .fire, comboWith: .storm),
        BuffDef(id: .cryoCore, name: "Cryo Core", desc: "Your skill freezes every foe in the room.",
                color: 0x9ad0ff, school: .frost, comboWith: .clockwork),
        BuffDef(id: .adrenaline, name: "Adrenaline", desc: "Getting hit makes you 40% faster and quicker to attack for 3s.",
                color: 0xff6a8a, school: .blood, comboWith: .storm),
        BuffDef(id: .bloodMoney, name: "Blood Money", desc: "Every 20 gold you pick up heals 1 HP.",
                color: 0xe0a040, school: .blood, comboWith: .clockwork),
        BuffDef(id: .cauterize, name: "Cauterize", desc: "Slaying a burning foe has a 15% chance to heal 1 HP.",
                color: 0xff6a4a, school: .fire, comboWith: .blood),
        BuffDef(id: .emberEngine, name: "Ember Engine", desc: "Slaying a burning foe takes 1s off your skill cooldown.",
                color: 0xffb060, school: .fire, comboWith: .clockwork),
        BuffDef(id: .blizzard, name: "Blizzard", desc: "Hitting a chilled foe may fling a shard of ice at another foe.",
                color: 0xc0f0ff, school: .frost, comboWith: .storm),
        BuffDef(id: .coldBlood, name: "Cold Blood", desc: "At half HP or less, foes near you are chilled.",
                color: 0x9ab0ff, school: .frost, comboWith: .blood),
        BuffDef(id: .dynamo, name: "Dynamo", desc: "Every kill restores 3 energy and speeds up your skill.",
                color: 0xffe08a, school: .storm, comboWith: .clockwork),
    ]

    static func get(_ id: BuffID) -> BuffDef { all.first { $0.id == id }! }

    /// Each hero is drawn to one school: its blessings come up twice as often.
    static func favored(by hero: HeroDef) -> School? {
        ["warden": .frost, "ranger": .storm, "pyro": .fire, "tinker": .clockwork, "brute": .blood, "phantom": .blood][hero.id]
    }

    /// Blessings from each school needed before that school's combos open.
    static let comboNeed = 2

    private static func schoolCounts(_ owned: [BuffID]) -> [School: Int] {
        owned.map { get($0) }.filter { !$0.isCombo }.reduce(into: [:]) { $0[$1.school, default: 0] += 1 }
    }

    /// How many more blessings each school of `combo` needs (empty when it's open).
    static func missing(_ combo: BuffDef, owned: [BuffID]) -> [(School, Int)] {
        guard let other = combo.comboWith else { return [] }
        let c = schoolCounts(owned)
        return [combo.school, other].compactMap { s in
            let n = comboNeed - c[s, default: 0]
            return n > 0 ? (s, n) : nil
        }
    }

    /// Combos the run qualifies for: it holds two blessings from each of the combo's schools.
    static func combosOpen(_ owned: [BuffID]) -> [BuffDef] {
        all.filter { $0.isCombo && !owned.contains($0.id) && missing($0, owned: owned).isEmpty }
    }

    /// The combo the run is closest to (for the hint on the blessing screen), e.g. "Thermal Shock needs
    /// 1 more Fire blessing". Nil before any school has a blessing, or when every combo is owned or open.
    static func comboHint(_ owned: [BuffID]) -> String? {
        let started = Set(owned.map { get($0) }.filter { !$0.isCombo }.map(\.school))
        let near = all.filter { b in
            guard let other = b.comboWith, !owned.contains(b.id) else { return false }
            return started.contains(b.school) || started.contains(other)
        }.map { ($0, missing($0, owned: owned)) }.filter { !$0.1.isEmpty }
        guard let (combo, need) = near.min(by: { $0.1.reduce(0) { $0 + $1.1 } < $1.1.reduce(0) { $0 + $1.1 } }) else { return nil }
        let parts = need.map { "\($0.1) more \($0.0.name)" }
        let total = need.reduce(0) { $0 + $1.1 }
        return "\(combo.name) needs " + parts.joined(separator: " and ") + (total == 1 ? " blessing" : " blessings")
    }

    /// The combo that picking `b` would open, if any.
    static func opens(_ b: BuffDef, owned: [BuffID]) -> BuffDef? {
        guard !b.isCombo else { return nil }
        let before = Set(combosOpen(owned).map(\.id))
        return combosOpen(owned + [b.id]).first { !before.contains($0.id) }
    }

    static func choices(_ n: Int, excluding owned: [BuffID], favored: School? = nil) -> [BuffDef] {
        var g = SystemRandomNumberGenerator()
        return choices(n, excluding: owned, favored: favored, using: &g)
    }

    /// `n` different blessings the run doesn't have. When a combo is open, one of them is always a combo.
    static func choices<G: RandomNumberGenerator>(_ n: Int, excluding owned: [BuffID], favored: School? = nil,
                                                  using g: inout G) -> [BuffDef] {
        var picks: [BuffDef] = []
        if n > 0, let combo = combosOpen(owned).randomElement(using: &g) { picks.append(combo) }
        var pool = all.filter { !$0.isCombo && !owned.contains($0.id) }
        while picks.count < n && !pool.isEmpty {
            let weights = pool.map { $0.school == favored ? 2.0 : 1.0 }
            var roll = Double.random(in: 0..<weights.reduce(0, +), using: &g)
            var i = 0
            while i < pool.count - 1 && roll >= weights[i] { roll -= weights[i]; i += 1 }
            picks.append(pool.remove(at: i))
        }
        return picks
    }
}
