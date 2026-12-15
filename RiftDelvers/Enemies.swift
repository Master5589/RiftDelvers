import SpriteKit

/// Movement / AI archetype. Every `switch` over this lives in GameScene+Enemies.swift / EnemyBehaviors.swift.
enum Behavior {
    case chase, ranged, stationary, flyer, charger, bomber
    case summoner    // keeps distance and calls minions from telegraphed circles
    case teleporter  // blinks to a marked spot, then casts
    case burrower    // digs under the floor, surfaces under the player with a warning
    case shielder    // carries a shield that blocks shots from the front
    case support     // heals (support 0) or empowers (support 1) nearby allies
    case mineLayer   // drops proximity mines
    case lobber      // arcs shells onto a marked landing spot
    case dasher      // telegraphs a line, then dashes along it
    case orbiter     // keeps bullets orbiting, then flings them
    case laser       // stationary sweeping beam with a warning line
    case mimic       // disguised until the player comes close
    case ghost       // drifts through walls, phases in and out
    case leaper      // jumps onto a marked landing spot
}

enum Attack { case none, aimed(Int, CGFloat), ring(Int), burst(Int), homing(Int), sniper, spiral, curve(Int), lob(Int), orbit(Int) }

struct EnemyDef {
    let id: String
    let name: String
    let art: [String]
    let palette: [Character: UInt32]
    let hp: Int
    let speed: CGFloat
    let behavior: Behavior
    let attack: Attack
    let interval: TimeInterval
    var art2: [String]? = nil
    var bulletSpeed: CGFloat = 150
    var bulletColor: UInt32 = 0xff5a3a
    var contact = 1
    var damage = 1
    var scale: CGFloat = 1
    var radius: CGFloat = 12
    var deathRing = 0
    var animRate: TimeInterval = 0.3
    var splitInto: String? = nil
    var splitCount = 2
    var summonID: String? = nil
    var trail: UInt32? = nil
    var shieldArt: [String]? = nil
    var shieldPal: [Character: UInt32] = [:]
    var disguise: [String]? = nil
    var beams = 1
    var support = 0
    var lobPuddle = false
    var moundColor: UInt32 = 0x6a5a48
    var hover = false

    init(_ id: String, _ name: String, _ art: [String], _ pal: [Character: UInt32], hp: Int, speed: CGFloat,
         _ b: Behavior, _ a: Attack, every: TimeInterval) {
        self.id = id; self.name = name; self.art = art; palette = pal; self.hp = hp; self.speed = speed
        behavior = b; attack = a; interval = every
    }

    func with(_ f: (inout EnemyDef) -> Void) -> EnemyDef { var c = self; f(&c); return c }

    var texture: SKTexture { PixelArt.texture("e_\(id)", art, palette, rim: true) }
    var flashTexture: SKTexture { PixelArt.texture("e_\(id)", art, palette, white: true) }
    /// All animation frames (normal, flash).
    var frames: [(SKTexture, SKTexture)] {
        var f = [(texture, flashTexture)]
        if let a2 = art2 { f.append((PixelArt.texture("e_\(id)_2", a2, palette, rim: true), PixelArt.texture("e_\(id)_2", a2, palette, white: true))) }
        return f
    }
    var disguiseTexture: SKTexture? { disguise.map { PixelArt.texture("e_\(id)_d", $0, palette, rim: true) } }
    var shieldTexture: SKTexture? { shieldArt.map { PixelArt.texture("sh_\(id)", $0, shieldPal) } }
    var floats: Bool { hover || behavior == .flyer || behavior == .ghost }
}

enum BossMove {
    case ringBurst, aimedVolley, charge, summon, spiral, spikes, homingShards, gapRing, flameSweep, quake, meteor, teleport
    // Knell, the Crypt Bell
    case toll, bellSlam, knellWave, graveCall, requiem
    // Bramble Colossus phase 2
    case thornBloom
    // Frost Matriarch phase 2
    case blizzard
    // The Rimeheart
    case crystalLance, iceWall, shatterField, frostCore
    // Cinder Tyrant phase 2
    case eruption
    // Old Crucible
    case slagLob, bellows, emberRain, moltenPour
    // The Primordial phase 2
    case riftBeams
}

struct BossDef {
    let id: String
    let name: String
    let title: String
    let art: [[String]]
    let palette: [Character: UInt32]
    let hp: Int
    let speed: CGFloat
    let moves: [BossMove]
    var phase2Moves: [BossMove] = []
    let minions: [String]
    let bulletColor: UInt32
    let scale: CGFloat
    let biome: Int
    var hover = false
    var animRate: TimeInterval = 0.4

    var texture: SKTexture { PixelArt.texture("boss_\(id)", art[0], palette, rim: true) }
    var flashTexture: SKTexture { PixelArt.texture("boss_\(id)", art[0], palette, white: true) }
    var frames: [(SKTexture, SKTexture)] {
        art.enumerated().map { i, rows in
            (PixelArt.texture("boss_\(id)_\(i)", rows, palette, rim: true), PixelArt.texture("boss_\(id)_\(i)", rows, palette, white: true))
        }
    }
}

enum Enemies {
    typealias A = EnemyArt

    static let all: [EnemyDef] = crypt + frost + forge + rift + grotto

    // MARK: Biome 4 - Sunken Grotto
    static let grotto: [EnemyDef] = [
        EnemyDef("tide_crab", "Tide Crab", A.tideCrab, A.tideCrabPal, hp: 16, speed: 70, .charger, .none, every: 2.2)
            .with { $0.art2 = A.tideCrab2; $0.radius = 13; $0.animRate = 0.18 },
        EnemyDef("lantern_eel", "Lantern Eel", A.lanternEel, A.lanternEelPal, hp: 13, speed: 62, .ranged, .curve(3), every: 2.2)
            .with { $0.art2 = A.lanternEel2; $0.bulletColor = 0x5affd8; $0.bulletSpeed = 135; $0.hover = true; $0.animRate = 0.35 },
        EnemyDef("bubble_puffer", "Bubble Puffer", A.bubblePuffer, A.bubblePufferPal, hp: 20, speed: 0, .stationary, .ring(10), every: 2.6)
            .with { $0.art2 = A.bubblePuffer2; $0.bulletColor = 0xb0f0ff; $0.bulletSpeed = 110; $0.radius = 13; $0.animRate = 0.6 },
        EnemyDef("reef_squid", "Reef Squid", A.reefSquid, A.reefSquidPal, hp: 15, speed: 50, .lobber, .lob(1), every: 2.5)
            .with { $0.art2 = A.reefSquid2; $0.bulletColor = 0x6a2a80; $0.lobPuddle = true; $0.animRate = 0.3 },
    ]

    // MARK: Biome 0 - Mossy Crypt
    static let crypt: [EnemyDef] = [
        EnemyDef("moss_slime", "Moss Slime", A.mossSlime, A.mossSlimePal, hp: 14, speed: 60, .chase, .none, every: 99)
            .with { $0.art2 = A.mossSlime2; $0.splitInto = "slimelet"; $0.splitCount = 2 },
        EnemyDef("slimelet", "Slimelet", A.slimelet, A.slimeletPal, hp: 5, speed: 84, .chase, .none, every: 99)
            .with { $0.art2 = A.slimelet2; $0.radius = 8; $0.animRate = 0.22 },
        EnemyDef("bog_goblin", "Bog Goblin", A.bogGoblin, A.bogGoblinPal, hp: 12, speed: 70, .ranged, .aimed(1, 0), every: 1.6)
            .with { $0.art2 = A.bogGoblin2; $0.animRate = 0.2 },
        EnemyDef("spore_shroom", "Spore Shroom", A.sporeShroom, A.sporeShroomPal, hp: 16, speed: 0, .stationary, .ring(8), every: 2.4)
            .with { $0.bulletColor = 0xd86aff },
        EnemyDef("cave_bat", "Crypt Bat", A.cryptBat, A.cryptBatPal, hp: 7, speed: 120, .flyer, .none, every: 99)
            .with { $0.art2 = A.cryptBat2; $0.radius = 10; $0.animRate = 0.12 },
        EnemyDef("goblin_shaman", "Bog Mender", A.goblinShaman, A.goblinShamanPal, hp: 15, speed: 55, .support, .aimed(1, 0), every: 2.4)
            .with { $0.bulletColor = 0x9aff5a; $0.support = 0 },
        EnemyDef("mire_spitter", "Mire Spitter", A.mireSpitter, A.mireSpitterPal, hp: 16, speed: 45, .lobber, .lob(1), every: 2.4)
            .with { $0.art2 = A.mireSpitter2; $0.bulletColor = 0x8ac85a; $0.radius = 13; $0.animRate = 0.45 },
        EnemyDef("tomb_grub", "Tomb Grub", A.tombGrub, A.tombGrubPal, hp: 18, speed: 75, .burrower, .ring(8), every: 2.6)
            .with { $0.art2 = A.tombGrub2; $0.bulletColor = 0xe8dcc0; $0.radius = 12; $0.animRate = 0.25 },
        EnemyDef("mourning_shade", "Mourning Shade", A.mourningShade, A.mourningShadePal, hp: 14, speed: 58, .ghost, .ring(6), every: 2.6)
            .with { $0.art2 = A.mourningShade2; $0.bulletColor = 0x9affe8; $0.bulletSpeed = 110; $0.animRate = 0.35 },
        EnemyDef("hungry_urn", "Hungry Urn", A.hungryUrn, A.hungryUrnPal, hp: 22, speed: 92, .mimic, .aimed(3, 0.5), every: 1.9)
            .with { $0.disguise = A.hungryUrnSleep; $0.radius = 12 },
        EnemyDef("barrow_guard", "Barrow Guard", A.barrowGuard, A.barrowGuardPal, hp: 26, speed: 42, .shielder, .aimed(3, 0.4), every: 2.2)
            .with { $0.art2 = A.barrowGuard2; $0.shieldArt = A.slabShield; $0.shieldPal = A.slabShieldPal; $0.bulletColor = 0x9affe8; $0.animRate = 0.28 },
        EnemyDef("sporemother", "Sporemother", A.sporemother, A.sporemotherPal, hp: 30, speed: 26, .summoner, .ring(6), every: 3.2)
            .with { $0.art2 = A.sporemother2; $0.summonID = "spore_pup"; $0.bulletColor = 0xd86aff; $0.radius = 15; $0.animRate = 0.5 },
        EnemyDef("spore_pup", "Spore Pup", A.sporePup, A.sporePupPal, hp: 4, speed: 96, .chase, .none, every: 99)
            .with { $0.art2 = A.sporePup2; $0.radius = 7; $0.animRate = 0.15 },
        EnemyDef("bloat_tick", "Bloat Tick", A.bloatTick, A.bloatTickPal, hp: 10, speed: 104, .bomber, .none, every: 99)
            .with { $0.art2 = A.bloatTick2; $0.radius = 11; $0.contact = 0; $0.animRate = 0.16 },
    ]

    // MARK: Biome 1 - Frost Hollow
    static let frost: [EnemyDef] = [
        EnemyDef("frost_slime", "Shard Slime", A.shardSlime, A.shardSlimePal, hp: 15, speed: 70, .chase, .none, every: 99)
            .with { $0.art2 = A.shardSlime2; $0.deathRing = 6; $0.bulletColor = 0x8fe8ff },
        EnemyDef("snow_goblin", "Snow Goblin", A.snowGoblin, A.snowGoblinPal, hp: 15, speed: 72, .ranged, .burst(3), every: 2.0)
            .with { $0.art2 = A.snowGoblin2; $0.bulletColor = 0x8fe8ff; $0.bulletSpeed = 180; $0.animRate = 0.2 },
        EnemyDef("ice_wisp", "Ice Wisp", A.iceWisp, A.iceWispPal, hp: 10, speed: 95, .flyer, .homing(1), every: 2.2)
            .with { $0.art2 = A.iceWisp2; $0.bulletColor = 0x8fe8ff; $0.radius = 10; $0.contact = 0; $0.animRate = 0.25 },
        EnemyDef("glacial_turret", "Glacial Pylon", A.glacialPylon, A.glacialPylonPal, hp: 22, speed: 0, .stationary, .spiral, every: 0.22)
            .with { $0.bulletColor = 0x8fe8ff; $0.bulletSpeed = 120 },
        EnemyDef("yeti", "Frostback Brute", A.frostback, A.frostbackPal, hp: 34, speed: 60, .charger, .none, every: 2.6)
            .with { $0.art2 = A.frostback2; $0.contact = 2; $0.scale = 1.1; $0.radius = 15; $0.animRate = 0.25 },
        EnemyDef("rime_hound", "Rime Hound", A.rimeHound, A.rimeHoundPal, hp: 16, speed: 82, .dasher, .none, every: 2.4)
            .with { $0.art2 = A.rimeHound2; $0.animRate = 0.14 },
        EnemyDef("rime_sentry", "Rime Sentry", A.rimeSentry, A.rimeSentryPal, hp: 24, speed: 0, .laser, .none, every: 3.0)
            .with { $0.bulletColor = 0x7ef0ff },
        EnemyDef("hoarfrost_seer", "Hoarfrost Seer", A.hoarfrostSeer, A.hoarfrostSeerPal, hp: 16, speed: 30, .teleporter, .aimed(5, 0.9), every: 2.6)
            .with { $0.art2 = A.hoarfrostSeer2; $0.bulletColor = 0x8fe8ff; $0.hover = true; $0.animRate = 0.4 },
        EnemyDef("frost_mite", "Frost Mite", A.frostMite, A.frostMitePal, hp: 12, speed: 58, .mineLayer, .none, every: 2.6)
            .with { $0.art2 = A.frostMite2; $0.bulletColor = 0x7ef0ff; $0.radius = 11; $0.animRate = 0.14 },
        EnemyDef("hail_totem", "Hail Totem", A.hailTotem, A.hailTotemPal, hp: 22, speed: 34, .orbiter, .orbit(4), every: 3.0)
            .with { $0.bulletColor = 0xc8f4ff; $0.bulletSpeed = 170 },
        EnemyDef("frost_jumper", "Frost Jumper", A.frostJumper, A.frostJumperPal, hp: 14, speed: 0, .leaper, .ring(6), every: 1.9)
            .with { $0.art2 = A.frostJumper2; $0.bulletColor = 0x8fe8ff; $0.animRate = 0.3 },
        EnemyDef("glacier_golem", "Glacier Golem", A.glacierGolem, A.glacierGolemPal, hp: 30, speed: 40, .shielder, .burst(3), every: 2.4)
            .with { $0.art2 = A.glacierGolem2; $0.shieldArt = A.iceShield; $0.shieldPal = A.iceShieldPal; $0.bulletColor = 0x8fe8ff
                $0.scale = 1.1; $0.radius = 15; $0.contact = 2; $0.animRate = 0.3 },
        EnemyDef("drift_maw", "Drift Maw", A.driftMaw, A.driftMawPal, hp: 20, speed: 80, .burrower, .ring(10), every: 2.4)
            .with { $0.bulletColor = 0xc8f4ff; $0.moundColor = 0xd8e8f8; $0.radius = 13 },
    ]

    // MARK: Biome 2 - Ember Forge
    static let forge: [EnemyDef] = [
        EnemyDef("magma_slime", "Magma Slime", A.magmaSlime, A.magmaSlimePal, hp: 18, speed: 80, .chase, .none, every: 99)
            .with { $0.art2 = A.magmaSlime2; $0.deathRing = 6; $0.bulletColor = 0xff8a2a; $0.splitInto = "magma_droplet" },
        EnemyDef("magma_droplet", "Magma Droplet", A.magmaDrop, A.magmaDropPal, hp: 6, speed: 100, .chase, .none, every: 99)
            .with { $0.art2 = A.magmaDrop2; $0.radius = 8; $0.animRate = 0.18; $0.trail = 0xff7a2a },
        EnemyDef("fire_imp", "Fire Imp", A.fireImp, A.fireImpPal, hp: 16, speed: 92, .ranged, .aimed(3, 0.35), every: 1.5)
            .with { $0.art2 = A.fireImp2; $0.bulletColor = 0xff8a2a; $0.bulletSpeed = 200; $0.animRate = 0.14; $0.hover = true },
        EnemyDef("burning_skull", "Burning Skull", A.burningSkull, A.burningSkullPal, hp: 12, speed: 125, .bomber, .none, every: 99)
            .with { $0.art2 = A.burningSkull2; $0.radius = 11; $0.contact = 0; $0.animRate = 0.12; $0.hover = true },
        EnemyDef("forge_sentinel", "Forge Sentinel", A.forgeSentinel, A.forgeSentinelPal, hp: 40, speed: 45, .ranged, .ring(12), every: 2.6)
            .with { $0.bulletColor = 0xff6a2a; $0.scale = 1.1; $0.radius = 15 },
        EnemyDef("cinder_mage", "Cinder Mage", A.cinderMage, A.cinderMagePal, hp: 18, speed: 60, .ranged, .sniper, every: 2.8)
            .with { $0.bulletColor = 0xffd23a; $0.bulletSpeed = 520; $0.damage = 2 },
        EnemyDef("slag_snail", "Slag Snail", A.slagSnail, A.slagSnailPal, hp: 24, speed: 36, .chase, .none, every: 99)
            .with { $0.art2 = A.slagSnail2; $0.trail = 0xff7a2a; $0.radius = 13; $0.animRate = 0.4 },
        EnemyDef("coal_beetle", "Coal Beetle", A.coalBeetle, A.coalBeetlePal, hp: 22, speed: 60, .dasher, .ring(6), every: 2.6)
            .with { $0.art2 = A.coalBeetle2; $0.bulletColor = 0xff8a2a; $0.radius = 12; $0.animRate = 0.12 },
        EnemyDef("smelter_turret", "Smelter", A.smelter, A.smelterPal, hp: 26, speed: 0, .laser, .none, every: 3.2)
            .with { $0.bulletColor = 0xffa53a },
        EnemyDef("sapper_bot", "Sapper Bot", A.sapperBot, A.sapperBotPal, hp: 14, speed: 62, .mineLayer, .none, every: 2.4)
            .with { $0.art2 = A.sapperBot2; $0.bulletColor = 0xff6a2a; $0.animRate = 0.15 },
        EnemyDef("gilded_mimic", "Gilded Mimic", A.gildedMimic, A.gildedMimicPal, hp: 28, speed: 105, .mimic, .ring(10), every: 2.0)
            .with { $0.disguise = A.gildedMimicSleep; $0.bulletColor = 0xffd23a; $0.radius = 13 },
        EnemyDef("ash_wraith", "Ash Wraith", A.ashWraith, A.ashWraithPal, hp: 18, speed: 62, .ghost, .aimed(3, 0.5), every: 2.2)
            .with { $0.art2 = A.ashWraith2; $0.bulletColor = 0xff8a2a; $0.animRate = 0.3 },
        EnemyDef("brazier_spirit", "Brazier Spirit", A.brazier, A.brazierPal, hp: 16, speed: 50, .support, .aimed(1, 0), every: 2.6)
            .with { $0.art2 = A.brazier2; $0.bulletColor = 0xff8a2a; $0.support = 1; $0.hover = true; $0.animRate = 0.14 },
        EnemyDef("mortar_golem", "Mortar Golem", A.mortarGolem, A.mortarGolemPal, hp: 30, speed: 34, .lobber, .lob(3), every: 2.8)
            .with { $0.bulletColor = 0xff6a2a; $0.scale = 1.1; $0.radius = 15; $0.lobPuddle = true },
    ]

    // MARK: Rift Core
    static let rift: [EnemyDef] = [
        EnemyDef("rift_slime", "Rift Slime", A.riftSlime, A.riftSlimePal, hp: 22, speed: 88, .chase, .none, every: 99)
            .with { $0.art2 = A.riftSlime2; $0.bulletColor = 0xc77dff; $0.splitInto = "rift_mote"; $0.splitCount = 3 },
        EnemyDef("rift_mote", "Rift Mote", A.riftMote, A.riftMotePal, hp: 6, speed: 112, .flyer, .none, every: 99)
            .with { $0.radius = 8 },
        EnemyDef("void_eye", "Void Watcher", A.voidWatcher, A.voidWatcherPal, hp: 26, speed: 70, .flyer, .ring(10), every: 2.2)
            .with { $0.art2 = A.voidWatcher2; $0.bulletColor = 0xff5ad8; $0.contact = 0; $0.animRate = 0.3 },
        EnemyDef("shard_stalker", "Shard Stalker", A.shardStalker, A.shardStalkerPal, hp: 22, speed: 85, .dasher, .ring(8), every: 2.2)
            .with { $0.art2 = A.shardStalker2; $0.bulletColor = 0x5af0ff; $0.hover = true; $0.animRate = 0.2 },
        EnemyDef("null_prism", "Null Prism", A.nullPrism, A.nullPrismPal, hp: 30, speed: 0, .laser, .none, every: 3.4)
            .with { $0.art2 = A.nullPrism2; $0.bulletColor = 0xff5ad8; $0.beams = 2; $0.animRate = 0.25 },
        EnemyDef("void_jelly", "Void Jelly", A.voidJelly, A.voidJellyPal, hp: 24, speed: 40, .orbiter, .orbit(5), every: 2.8)
            .with { $0.art2 = A.voidJelly2; $0.bulletColor = 0x5af0ff; $0.bulletSpeed = 180; $0.hover = true; $0.animRate = 0.35 },
        EnemyDef("echo_phantom", "Echo Phantom", A.echoPhantom, A.echoPhantomPal, hp: 22, speed: 40, .teleporter, .ring(12), every: 2.4)
            .with { $0.art2 = A.echoPhantom2; $0.bulletColor = 0xff5ad8; $0.hover = true; $0.animRate = 0.3 },
        EnemyDef("rift_herald", "Rift Herald", A.riftHerald, A.riftHeraldPal, hp: 34, speed: 25, .summoner, .homing(2), every: 3.0)
            .with { $0.art2 = A.riftHerald2; $0.summonID = "rift_mote"; $0.bulletColor = 0xc77dff; $0.hover = true; $0.animRate = 0.5 },
        EnemyDef("prism_bulwark", "Prism Bulwark", A.prismBulwark, A.prismBulwarkPal, hp: 34, speed: 45, .shielder, .aimed(5, 0.8), every: 2.4)
            .with { $0.art2 = A.prismBulwark2; $0.shieldArt = A.prismShield; $0.shieldPal = A.prismShieldPal; $0.bulletColor = 0x5af0ff
                $0.radius = 14; $0.animRate = 0.2 },
        EnemyDef("gravity_well", "Gravity Well", A.gravityWell, A.gravityWellPal, hp: 26, speed: 45, .ranged, .curve(6), every: 2.6)
            .with { $0.bulletColor = 0xc77dff; $0.bulletSpeed = 120; $0.hover = true },
    ]

    private static let index: [String: EnemyDef] = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    static func get(_ id: String) -> EnemyDef { index[id] ?? all[0] }

    /// Boss for a biome (each biome picks one of its bosses at random, 3 = Rift Core final boss).
    /// A biome with no bosses of its own yet borrows from Biome.base.
    /// Debug: RD_BOSS=<id> forces a specific boss.
    static func boss<G: RandomNumberGenerator>(biome: Int, using g: inout G) -> BossDef {
        if let id = ProcessInfo.processInfo.environment["RD_BOSS"], let b = bosses.first(where: { $0.id == id }) { return b }
        if let b = bosses.filter({ $0.biome == biome }).randomElement(using: &g) { return b }
        return bosses.filter { $0.biome == Biome.base(biome) }.randomElement(using: &g) ?? bosses[3]
    }

    /// Spawn pool for a biome; a def listed twice is twice as likely. Debug: RD_ENEMY=id1,id2 overrides it.
    static func pool(biome: Int) -> [EnemyDef] {
        if let ids = ProcessInfo.processInfo.environment["RD_ENEMY"] {
            let list = ids.split(separator: ",").map { String($0) }.filter { index[$0] != nil }
            if !list.isEmpty { return list.map(get) }
        }
        switch biome {
        case Biome.grotto: return ["tide_crab", "tide_crab", "lantern_eel", "lantern_eel", "bubble_puffer", "reef_squid", "reef_squid",
                                   "cave_bat", "mourning_shade", "tomb_grub"].map(get)
        case Biome.ruins, Biome.spire: return pool(biome: Biome.base(biome))   // until they have their own monsters
        case 0: return ["moss_slime", "moss_slime", "bog_goblin", "bog_goblin", "spore_shroom", "cave_bat", "cave_bat", "goblin_shaman",
                        "mire_spitter", "tomb_grub", "mourning_shade", "hungry_urn", "barrow_guard", "sporemother", "bloat_tick"].map(get)
        case 1: return ["frost_slime", "frost_slime", "snow_goblin", "snow_goblin", "ice_wisp", "glacial_turret", "yeti", "rime_hound",
                        "rime_sentry", "hoarfrost_seer", "frost_mite", "hail_totem", "frost_jumper", "glacier_golem", "drift_maw"].map(get)
        case 2: return ["magma_slime", "magma_slime", "fire_imp", "fire_imp", "burning_skull", "forge_sentinel", "cinder_mage", "slag_snail",
                        "coal_beetle", "smelter_turret", "sapper_bot", "gilded_mimic", "ash_wraith", "brazier_spirit", "mortar_golem"].map(get)
        default: return ["rift_slime", "rift_slime", "void_eye", "void_eye", "shard_stalker", "null_prism", "void_jelly", "echo_phantom",
                         "rift_herald", "prism_bulwark", "gravity_well", "fire_imp", "cinder_mage", "hoarfrost_seer"].map(get)
        }
    }

    /// Index 3 must stay The Primordial (the main menu draws it).
    static let bosses: [BossDef] = [
        BossDef(id: "bramble", name: "Bramble Colossus", title: "Heart of the Crypt", art: [A.bramble, A.bramble2],
                palette: A.bramblePal, hp: 520, speed: 55, moves: [.ringBurst, .aimedVolley, .charge, .summon], phase2Moves: [.thornBloom],
                minions: ["moss_slime", "cave_bat"], bulletColor: 0x9aff5a, scale: 1.65, biome: 0, animRate: 0.5),
        BossDef(id: "matriarch", name: "Frost Matriarch", title: "Queen of the Hollow", art: [A.matriarch, A.matriarch2],
                palette: A.matriarchPal, hp: 700, speed: 60, moves: [.spiral, .spikes, .homingShards, .gapRing, .teleport], phase2Moves: [.blizzard],
                minions: ["frost_slime", "ice_wisp"], bulletColor: 0x8fe8ff, scale: 1.75, biome: 1, hover: true, animRate: 0.45),
        BossDef(id: "tyrant", name: "Cinder Tyrant", title: "Lord of the Forge", art: [A.tyrant, A.tyrant2],
                palette: A.tyrantPal, hp: 880, speed: 65, moves: [.flameSweep, .quake, .meteor, .charge, .summon], phase2Moves: [.eruption],
                minions: ["fire_imp", "burning_skull"], bulletColor: 0xff8a2a, scale: 1.65, biome: 2, animRate: 0.35),
        BossDef(id: "primordial", name: "The Primordial", title: "First Light of the Rift", art: [A.primordial, A.primordial2],
                palette: A.primordialPal, hp: 1500, speed: 60,
                moves: [.ringBurst, .spiral, .spikes, .gapRing, .flameSweep, .meteor, .homingShards, .teleport, .summon], phase2Moves: [.riftBeams],
                minions: ["rift_slime", "void_eye"], bulletColor: 0xff5ad8, scale: 2.5, biome: 3, hover: true, animRate: 0.5),
        BossDef(id: "knell", name: "Knell", title: "The Crypt Bell Tolls", art: [A.knell, A.knell2, A.knell, A.knell3],
                palette: A.knellPal, hp: 560, speed: 45, moves: [.toll, .bellSlam, .knellWave, .graveCall], phase2Moves: [.requiem],
                minions: ["mourning_shade", "tomb_grub"], bulletColor: 0x9affe8, scale: 1.7, biome: 0, hover: true, animRate: 0.3),
        BossDef(id: "rimeheart", name: "The Rimeheart", title: "Frozen Engine of the Hollow", art: [A.rimeheart, A.rimeheart2],
                palette: A.rimeheartPal, hp: 760, speed: 50, moves: [.crystalLance, .iceWall, .shatterField, .charge], phase2Moves: [.frostCore],
                minions: ["frost_mite"], bulletColor: 0x7ef0ff, scale: 1.6, biome: 1, animRate: 0.4),
        BossDef(id: "crucible", name: "Old Crucible", title: "Belly of the Forge", art: [A.crucible, A.crucible2],
                palette: A.cruciblePal, hp: 900, speed: 48, moves: [.slagLob, .bellows, .emberRain, .summon], phase2Moves: [.moltenPour],
                minions: ["magma_slime", "sapper_bot"], bulletColor: 0xff7a2a, scale: 1.6, biome: 2, animRate: 0.35),
        BossDef(id: "leviathan", name: "Coral Leviathan", title: "Maw of the Grotto", art: [A.leviathan, A.leviathan2],
                palette: A.leviathanPal, hp: 540, speed: 50, moves: [.gapRing, .spiral, .aimedVolley, .charge, .summon], phase2Moves: [.homingShards],
                minions: ["tide_crab", "bubble_puffer"], bulletColor: 0x5affd8, scale: 1.65, biome: Biome.grotto, hover: true, animRate: 0.45),
    ]
}
