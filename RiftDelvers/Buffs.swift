import UIKit

enum BuffID: String, CaseIterable {
    case vitality, plating, reservoir, sharpshooter, rapidFire, swiftness, ricochet, piercing, multishot
    case powerShot, volatile, bloodthirst, magnet, fortune, secondWind, deflector, burnRounds, frostRounds
    case bigBullets, thrift, quickRecharge, focus
}

struct BuffDef {
    let id: BuffID
    let name: String
    let desc: String
    let color: UInt32
}

enum Buffs {
    static let all: [BuffDef] = [
        BuffDef(id: .vitality, name: "Vitality", desc: "+2 max HP and heal 2.", color: 0xe0384a),
        BuffDef(id: .plating, name: "Plating", desc: "+2 max armor.", color: 0xa9b0c0),
        BuffDef(id: .reservoir, name: "Reservoir", desc: "+60 max energy.", color: 0x4fa8ff),
        BuffDef(id: .sharpshooter, name: "Sharpshooter", desc: "+15% critical chance.", color: 0xffe066),
        BuffDef(id: .rapidFire, name: "Rapid Fire", desc: "Weapons attack 15% faster.", color: 0xff9a3a),
        BuffDef(id: .swiftness, name: "Swiftness", desc: "+15% movement speed.", color: 0x7ef0c0),
        BuffDef(id: .ricochet, name: "Ricochet", desc: "Bullets bounce off walls once more.", color: 0xffb04a),
        BuffDef(id: .piercing, name: "Piercing", desc: "Bullets pierce one extra enemy.", color: 0xd0d0e0),
        BuffDef(id: .multishot, name: "Multishot", desc: "Guns fire one extra bullet.", color: 0xff7af0),
        BuffDef(id: .powerShot, name: "Power Shot", desc: "+20% damage with all weapons.", color: 0xff5a3a),
        BuffDef(id: .volatile, name: "Volatile", desc: "Slain enemies explode, hurting others.", color: 0xff6a2a),
        BuffDef(id: .bloodthirst, name: "Bloodthirst", desc: "5% chance to heal 1 HP on kill.", color: 0xb0203a),
        BuffDef(id: .magnet, name: "Magnet", desc: "Pick up loot from much farther away.", color: 0xc0c0ff),
        BuffDef(id: .fortune, name: "Fortune", desc: "Enemies drop 50% more gold.", color: 0xf5c542),
        BuffDef(id: .secondWind, name: "Second Wind", desc: "Heal 2 HP at the start of every floor.", color: 0x6ee06e),
        BuffDef(id: .deflector, name: "Deflector", desc: "Melee attacks reflect bullets at enemies.", color: 0x8fe8ff),
        BuffDef(id: .burnRounds, name: "Burning Rounds", desc: "20% chance for bullets to ignite.", color: 0xff8a2a),
        BuffDef(id: .frostRounds, name: "Frost Rounds", desc: "20% chance for bullets to chill.", color: 0x8fe8ff),
        BuffDef(id: .bigBullets, name: "Heavy Caliber", desc: "Bullets are 50% larger.", color: 0xd8b08a),
        BuffDef(id: .thrift, name: "Thrift", desc: "25% chance for attacks to cost no energy.", color: 0x5ae0ff),
        BuffDef(id: .quickRecharge, name: "Quick Recharge", desc: "Armor regenerates twice as fast.", color: 0xa9b0c0),
        BuffDef(id: .focus, name: "Focus", desc: "Skill cooldown reduced by 25%.", color: 0xc77dff),
    ]

    static func get(_ id: BuffID) -> BuffDef { all.first { $0.id == id }! }

    static func choices(_ n: Int, excluding owned: [BuffID]) -> [BuffDef] {
        var g = SystemRandomNumberGenerator()
        return choices(n, excluding: owned, using: &g)
    }

    static func choices<G: RandomNumberGenerator>(_ n: Int, excluding owned: [BuffID], using g: inout G) -> [BuffDef] {
        Array(all.filter { !owned.contains($0.id) }.shuffled(using: &g).prefix(n))
    }
}
