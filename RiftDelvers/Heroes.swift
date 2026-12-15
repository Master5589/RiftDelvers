import SpriteKit

enum SkillKind { case aegis, shadowstep, flameNova, sentry, frenzy, chrono }

struct HeroDef {
    let id: String
    let name: String
    let title: String
    let hp: Int
    let armor: Int
    let energy: Int
    let crit: Int
    let speed: CGFloat
    let skill: SkillKind
    let skillName: String
    let skillDesc: String
    let skillUpgrade: String
    let cooldown: TimeInterval
    let startWeapon: String
    let cost: Int
    let rig: HeroRig
    /// "s" is the hand / glove colour used for the weapon hand.
    let palette: [Character: UInt32]
    /// Floats above the ground instead of walking (bobbing hover, no footsteps).
    var hovers = false

    /// Texture for one animation pose (cached by PixelArt).
    func poseTexture(_ pose: HeroPose, white: Bool = false) -> SKTexture {
        PixelArt.texture("hero_\(id)_\(pose.rawValue)", rig.rows(pose), palette, white: white, rim: true)
    }

    var texture: SKTexture { poseTexture(.idle0) }
    var walkTexture: SKTexture { poseTexture(.walk0) }
    var flashTexture: SKTexture { poseTexture(.idle0, white: true) }
    /// 2-frame breathing idle.
    var idleTextures: [SKTexture] { HeroPose.idle.map { poseTexture($0) } }
    /// 4-frame walk cycle (contact, pass, contact, pass).
    var walkTextures: [SKTexture] { HeroPose.walk.map { poseTexture($0) } }
    /// Lying on the ground (18x16 art pixels).
    var fallenTexture: SKTexture { poseTexture(.fallen) }

    var skillIcon: SKTexture {
        switch skill {
        case .aegis:
            return PixelArt.texture("hsk_aegis", Sprites.heroIconAegis,
                                    ["k": 0x0d0b14, "M": 0xf2c94c, "N": 0xb8862a, "h": 0xfff2a8, "B": 0x3a62b8, "C": 0x6f9be8, "b": 0x27427f])
        case .shadowstep:
            return PixelArt.texture("hsk_step", Sprites.heroIconStep, ["k": 0x0d0b14, "h": 0xf0e0ff, "A": 0xb07dff, "a": 0x6a3ab0])
        case .flameNova:
            return PixelArt.texture("hsk_nova", Sprites.heroIconNova,
                                    ["k": 0x2a0a0a, "y": 0xd8402a, "Y": 0xff9a2a, "h": 0xffe066, "w": 0xfffbe0])
        case .sentry:
            return HeroFX.turretTexture
        case .frenzy:
            return PixelArt.texture("hsk_fist", Sprites.heroIconFist, ["k": 0x2a0a0a, "S": 0xffd0a8, "s": 0xe8a878, "q": 0xa86c44])
        case .chrono:
            return PixelArt.texture("hsk_chrono", Sprites.heroIconHourglass,
                                    ["k": 0x0d0b14, "M": 0xd8b060, "N": 0x8a6a30, "w": 0xd8f4ff, "g": 0x7ef0ff, "G": 0x2aa8c8])
        }
    }

    static let all: [HeroDef] = [
        HeroDef(id: "warden", name: "Warden", title: "Sworn Shield", hp: 7, armor: 6, energy: 180, crit: 5, speed: 150,
                skill: .aegis, skillName: "Aegis",
                skillDesc: "Raise a barrier that destroys enemy bullets and blocks all damage for 3.5s.",
                skillUpgrade: "Aegis lasts 5s and reflects bullets back at enemies.",
                cooldown: 9, startWeapon: "service_pistol", cost: 0,
                rig: HeroRig(upper: Sprites.heroWardenUpper, legs: Sprites.heroBootLegs, closedEyes: ["e": "v"]),
                palette: ["k": 0x0d0b14, "W": 0xf4f7fb, "H": 0xc3cad6, "h": 0x8a93a6, "d": 0x5a6276, "v": 0x1c1a2a,
                          "e": 0x7ef0ff, "R": 0xd83a3e, "r": 0x9a2232, "P": 0xff7a6a, "B": 0x3a62b8, "C": 0x5f8be0,
                          "b": 0x27427f, "m": 0xf2c94c, "n": 0x5a3a2a, "L": 0x8a93a6, "l": 0x5a6276, "F": 0x4a4f62,
                          "f": 0x343848, "s": 0xc3cad6]),
        HeroDef(id: "ranger", name: "Ranger", title: "Wild Scout", hp: 5, armor: 4, energy: 200, crit: 15, speed: 168,
                skill: .shadowstep, skillName: "Shadowstep",
                skillDesc: "Dash invulnerably. Your next 3 shots are guaranteed critical hits.",
                skillUpgrade: "Shadowstep cools down 40% faster and grants 5 critical shots.",
                cooldown: 3.5, startWeapon: "longbow", cost: 0,
                rig: HeroRig(upper: Sprites.heroRangerUpper, legs: Sprites.heroBootLegs, closedEyes: ["e": "q"]),
                palette: ["k": 0x0d0b14, "G": 0x78c35a, "H": 0x3f8a46, "h": 0x2a5e30, "j": 0x1b3d22, "s": 0xf0c09a,
                          "q": 0xc98f6e, "e": 0x1a1420, "B": 0x8a5a34, "b": 0x5e3c22, "m": 0xd8b060, "n": 0x4a321f,
                          "L": 0x5a6a3a, "l": 0x3e4a28, "F": 0x7a5434, "f": 0x4a321f]),
        HeroDef(id: "pyro", name: "Pyromancer", title: "Ash Scholar", hp: 4, armor: 4, energy: 260, crit: 5, speed: 150,
                skill: .flameNova, skillName: "Flame Nova",
                skillDesc: "Unleash a ring of 24 fireballs that ignite enemies.",
                skillUpgrade: "Flame Nova fires two rings and burns hotter.",
                cooldown: 6, startWeapon: "ember_wand", cost: 60,
                rig: HeroRig(upper: Sprites.heroPyroUpper, legs: Sprites.heroRobeLegs),
                palette: ["k": 0x0d0b14, "P": 0xff7060, "R": 0xc8343a, "r": 0x8a1f2c, "Y": 0xffe066, "y": 0xff8a2a,
                          "A": 0xd8d4e0, "a": 0x9a96aa, "s": 0xf0c09a, "q": 0xc98f6e, "n": 0xdff6ff, "D": 0xb8b4c4,
                          "C": 0x8a8698, "c": 0x625e74, "x": 0x46425a, "F": 0x3a2a22, "f": 0x2a1e18]),
        HeroDef(id: "tinker", name: "Tinker", title: "Gear Savant", hp: 5, armor: 5, energy: 220, crit: 5, speed: 152,
                skill: .sentry, skillName: "Sentry",
                skillDesc: "Deploy an auto-turret that shoots the nearest enemy for 10s.",
                skillUpgrade: "Deploys two sentries that fire faster.",
                cooldown: 12, startWeapon: "rivet_gun", cost: 120,
                rig: HeroRig(upper: Sprites.heroTinkerUpper, legs: Sprites.heroBootLegs),
                palette: ["k": 0x0d0b14, "O": 0xe3823a, "Q": 0xffb060, "o": 0xa85420, "m": 0xd8b060, "g": 0x5ad8ff,
                          "G": 0x2a8ab8, "w": 0xe8fbff, "S": 0x6a7a8c, "t": 0x46525e, "s": 0xf0c09a, "q": 0xc98f6e,
                          "n": 0x4a3228, "W": 0xb8c0c8, "L": 0x5a6a7a, "l": 0x3e4a56, "F": 0x6a4a3a, "f": 0x4a3228]),
        HeroDef(id: "brute", name: "Brute", title: "Pit Champion", hp: 9, armor: 3, energy: 150, crit: 5, speed: 145,
                skill: .frenzy, skillName: "Frenzy",
                skillDesc: "For 5s: double fire rate, +30% speed and damage, no energy cost.",
                skillUpgrade: "Frenzy lasts 7s and heals 1 HP.",
                cooldown: 12, startWeapon: "rusty_cleaver", cost: 200,
                rig: HeroRig(upper: Sprites.heroBruteUpper, legs: Sprites.heroBootLegs, closedEyes: ["E": "q", "e": "k"]),
                palette: ["k": 0x0d0b14, "w": 0xf0e4c8, "u": 0xb8a888, "I": 0x9a9aaa, "J": 0xc8c8d4, "i": 0x62626e,
                          "j": 0x3e3e4a, "s": 0xe0a878, "S": 0xf4c898, "q": 0xa86c44, "e": 0x1a1420, "E": 0xffffff,
                          "B": 0x8a5a34, "b": 0x5e3c22, "m": 0xf2c94c, "M": 0xb08a2a, "R": 0xb83a3a, "L": 0x6b4a2e,
                          "l": 0x4a321f, "F": 0x3a2a1e, "f": 0x2a1e14]),
        HeroDef(id: "phantom", name: "Phantom", title: "Veil Walker", hp: 4, armor: 5, energy: 200, crit: 20, speed: 160,
                skill: .chrono, skillName: "Chrono Field",
                skillDesc: "Slow all enemies and their bullets to 30% speed for 4s.",
                skillUpgrade: "Chrono Field lasts 6s and slows to 15%.",
                cooldown: 12, startWeapon: "hex_pistol", cost: 300,
                rig: HeroRig(upper: Sprites.heroPhantomUpper, legs: Sprites.heroVeilLegs, closedEyes: ["e": "v", "E": "v"]),
                palette: ["k": 0x0d0a12, "V": 0xa47ae0, "U": 0x7048b0, "u": 0x4a2c82, "z": 0x321c5a, "v": 0x08060e,
                          "e": 0xff5ad8, "E": 0xffd6f6, "s": 0x8a68c0, "m": 0xc8c0e8],
                hovers: true),
    ]

    static func get(_ id: String) -> HeroDef { all.first { $0.id == id } ?? all[0] }
}
