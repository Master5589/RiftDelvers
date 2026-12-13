import SpriteKit

enum WeaponKind { case gun, laser, melee, charge, lightning }
enum StatusEffect { case none, burn, freeze, poison }

/// Special firing behaviour layered on top of `WeaponKind` (see WeaponMechanics.swift).
enum WeaponMech {
    case none
    case burst       // N-round bursts
    case spinup      // fire rate ramps up while the trigger is held
    case beam        // sustained laser while held
    case flame       // short-range cone of growing flame puffs
    case lob         // arcing grenade / mortar shell (fuse, cluster or cloud payload)
    case mine        // proximity mines
    case sticky      // bombs that stick to the first thing they hit, then blow
    case disc        // spinning discs that ricochet from enemy to enemy
    case bubble      // slow, huge bubbles that grind enemies and pop bullets
    case orbit       // orbs circle the player, then launch when the ring is full
    case javelin     // charged throw that pierces everything and sticks in walls
    case thrust      // long narrow spear stab with a sweet spot at the tip
    case whip        // curved lash with a cracking tip (negative knock pulls)
    case dual        // two guns that alternate
    case cloud       // glob that bursts into a lingering poison cloud
    case tesla       // slow orb that zaps nearby enemies as it flies
    case rocket      // accelerating rockets with smoke trails
    case split       // slug that shatters into a cone of shards
    case chargeBeam  // charged laser whose width scales with charge
    case prism       // laser that reflects off walls
    case vortex      // gravity orb that drags enemies in, then implodes
    case smite       // lightning called down from the sky onto enemies
}

/// Projectile look for gun rounds.
enum ShotShape { case round, tracer, pellet, needle, arrow, bolt, star, shell, glob }

/// A weapon sprite template: outlined pixel rows plus where the hand holds it.
struct WeaponIcon: Equatable {
    let key: String
    /// Pixel rows (k outline already applied). Pointing right, grip on the left.
    let rows: [String]
    /// Where the hand holds the weapon, as a fraction of the sprite (x from left, y from bottom).
    let grip: CGPoint
    let ejectsShells: Bool

    init(_ key: String, grip: CGPoint, shells: Bool, _ rows: [String]) {
        self.key = key
        self.rows = rows
        self.grip = grip
        ejectsShells = shells
    }

    static func == (a: WeaponIcon, b: WeaponIcon) -> Bool { a.key == b.key }

    // Legacy template names (kept for compatibility).
    static var pistol: WeaponIcon { servicePistol }
    static var smg: WeaponIcon { scoutSmg }
    static var shotgun: WeaponIcon { scattergun }
    static var rifle: WeaponIcon { marksman }
    static var sniper: WeaponIcon { longshot }
    static var launcher: WeaponIcon { thunderCannon }
    static var laser: WeaponIcon { pulseLaser }
    static var staff: WeaponIcon { starfallStaff }
    static var wand: WeaponIcon { emberWand }
    static var bow: WeaponIcon { longbow }
    static var crossbow: WeaponIcon { huntersCrossbow }
    static var sword: WeaponIcon { ironLongsword }
    static var katana: WeaponIcon { blazingKatana }
    static var dagger: WeaponIcon { quickDagger }
    static var cleaver: WeaponIcon { rustyCleaver }
    static var hammer: WeaponIcon { titanHammer }
    static var halberd: WeaponIcon { frostHalberd }
    static var scythe: WeaponIcon { eclipseScythe }
    static var gatling: WeaponIcon { gatlingGrinder }
    static var boomerang: WeaponIcon { moonrang }
    static var rod: WeaponIcon { stormRod }
}

struct WeaponDef {
    let id: String
    let name: String
    let kind: WeaponKind
    let icon: WeaponIcon
    let rarity: Int
    var damage: Int
    var energy: Int
    var interval: TimeInterval
    var count = 1
    var spread: CGFloat = 0
    var inaccuracy: CGFloat = 0.04
    var speed: CGFloat = 560
    var bulletSize = 3
    var color: UInt32 = 0xffe066
    var crit = 0
    var pierce = 0
    var bounce = 0
    var explosion: CGFloat = 0
    var homing: CGFloat = 0
    var effect: StatusEffect = .none
    var effectChance = 0.0
    var range: CGFloat = 60
    var arc: CGFloat = 2.0
    var knock: CGFloat = 50
    var life: TimeInterval = 1.3
    var wave = false
    var chargeTime: TimeInterval = 0
    var boomerang = false
    let palette: [UInt32]   // M, m, h, G, g, a, A

    // Mechanics
    var mech: WeaponMech = .none
    var shape: ShotShape = .round
    var burst = 3                       // .burst rounds per trigger pull
    var burstGap: TimeInterval = 0.07   // .burst delay between rounds
    var spinSlow = 4.0                  // .spinup interval multiplier at zero spin
    var spinTime: TimeInterval = 1.2    // .spinup seconds to reach full speed
    var energyEvery = 1                 // pay energy only on every Nth shot / tick
    var fuse: TimeInterval = 0          // .lob / .sticky / .mine fuse
    var zone: CGFloat = 0               // cloud / tesla / vortex radius
    var splitCount = 0                  // cluster bomblets or split shards
    var maxActive = 4                   // .mine / .orbit cap
    var curve: CGFloat = 0              // boomerang curve (rad/s)
    var beamWidth: CGFloat = 8          // beam / laser thickness, thrust width
    var muzzleFlash = true

    init(_ id: String, _ name: String, _ kind: WeaponKind, _ icon: WeaponIcon, r: Int, dmg: Int, en: Int,
         cd: TimeInterval, pal: [UInt32]) {
        self.id = id; self.name = name; self.kind = kind; self.icon = icon
        rarity = r; damage = dmg; energy = en; interval = cd; palette = pal
    }

    func with(_ f: (inout WeaponDef) -> Void) -> WeaponDef { var c = self; f(&c); return c }

    /// Letter -> colour map for the weapon sprite (see WeaponIcons.swift for the letter legend).
    var paletteMap: [Character: UInt32] {
        ["k": 0x0d0b14, "K": 0x2a2433, "M": palette[0], "m": palette[1], "h": palette[2], "d": darken(palette[1], 0.45),
         "G": palette[3], "g": palette[4], "r": lighten(palette[3], 0.28), "a": palette[5], "b": darken(palette[5], 0.4),
         "c": lighten(palette[5], 0.45), "A": palette[6], "w": lighten(palette[6], 0.65), "s": 0xeae2cc]
    }

    var texture: SKTexture { PixelArt.texture("w_\(id)", icon.rows, paletteMap) }
    var rarityColor: UIColor { UIColor(hex: K.rarityColors[rarity]) }
    var price: Int { [18, 30, 48, 70, 105, 160][rarity] }
}

enum Weapons {
    // Palettes: metal, metal shade, highlight, grip, grip shade, accent, glow
    private static let steel: [UInt32] = [0xb8c2d0, 0x6e7688, 0xf0f6ff, 0x6b4a2e, 0x4a3220, 0xd04a3a, 0xffe066]
    private static let gunmetal: [UInt32] = [0x5c6070, 0x34363f, 0x9aa0b0, 0x3a3a44, 0x24242c, 0xff5a5a, 0xffb0a0]
    private static let gold: [UInt32] = [0xf2c94c, 0xb0842a, 0xfff6c0, 0x5a3a8a, 0x3a2460, 0xff5ad8, 0xffffff]
    private static let frost: [UInt32] = [0x9fe8ff, 0x4a9ac0, 0xffffff, 0x3a5fb0, 0x26407a, 0x5ae0ff, 0xe0fbff]
    private static let fire: [UInt32] = [0xe0503a, 0x8a2a20, 0xffb08a, 0x3a2a2a, 0x221616, 0xffa53a, 0xffe066]
    private static let venom: [UInt32] = [0x7ad85a, 0x3e8a30, 0xd8ffb0, 0x4a3426, 0x2e2018, 0xb0ff5a, 0xeaffc0]
    private static let arcane: [UInt32] = [0xb07dff, 0x5a3a9a, 0xe8d0ff, 0x2a1a44, 0x1a1030, 0xff6ae8, 0xffd0f8]
    private static let wood: [UInt32] = [0xc0c6d0, 0x7a8090, 0xffffff, 0xa86a3a, 0x6e4426, 0xd8b070, 0xfff0c0]
    private static let rust: [UInt32] = [0xb07a5a, 0x6e4430, 0xe0b090, 0x5a3a26, 0x3a2418, 0x8a8a8a, 0xd0d0d0]
    private static let storm: [UInt32] = [0x9aa8c0, 0x56607a, 0xe8f0ff, 0x2e3a5a, 0x1e2640, 0x5ae0ff, 0xe8fcff]
    private static let copper: [UInt32] = [0xd8875a, 0x8f4f33, 0xffc8a0, 0x3c3442, 0x26202c, 0x5ae0ff, 0xd8fbff]
    private static let jungle: [UInt32] = [0x8a9a6a, 0x55603e, 0xc8d4a0, 0x6b4a2e, 0x4a3220, 0xe0b040, 0xfff0a0]
    private static let candy: [UInt32] = [0xff8ac8, 0xc0508a, 0xffd8ee, 0x5ad0e0, 0x2e8aa0, 0xfff07a, 0xffffff]
    private static let obsidian: [UInt32] = [0x4a4060, 0x2a2238, 0x8a7aa8, 0x6a2a3a, 0x441a26, 0xff4a6a, 0xffb0c0]
    private static let bone: [UInt32] = [0xe8dcc0, 0xa8987a, 0xfffaf0, 0x5a4a3a, 0x3a2e24, 0x8a3a3a, 0xff8a6a]
    private static let solar: [UInt32] = [0xffb03a, 0xc0661e, 0xfff0b0, 0x7a2a1a, 0x4a160e, 0xfff27a, 0xffffff]
    private static let abyss: [UInt32] = [0x3a4a7a, 0x222c4a, 0x7a8ac8, 0x1a1a2a, 0x0f0f18, 0xb05aff, 0x8affff]
    private static let jade: [UInt32] = [0x5ad8a8, 0x2a8a6a, 0xc8ffe8, 0x6a3a2a, 0x44241a, 0xf2c94c, 0xfff6c0]
    private static let brass: [UInt32] = [0xd8b050, 0x8f6a26, 0xfff0b0, 0x6e4426, 0x4a2c18, 0x3a8a8a, 0x9affff]
    private static let plum: [UInt32] = [0x8a4a8a, 0x562a56, 0xd08ad0, 0x2e2a3a, 0x1c1826, 0x8aff5a, 0xe0ffc0]
    private static let crimson: [UInt32] = [0xc8344a, 0x7a1a2a, 0xff8a9a, 0x2a2228, 0x18141a, 0xf2c94c, 0xfff6c0]
    private static let aurora: [UInt32] = [0x7af0d8, 0x3a9ab0, 0xe8fff8, 0x5a3a9a, 0x3a2470, 0xff7ae0, 0xffffff]
    private static let toxic: [UInt32] = [0xc8c040, 0x8a8420, 0xfff8a0, 0x3a3a2a, 0x24241a, 0x7ad85a, 0xd8ffb0]
    private static let glacier: [UInt32] = [0xe0f4ff, 0x8ab8d8, 0xffffff, 0x4a5a7a, 0x2e3a52, 0x5ae0ff, 0xc8fbff]
    private static let military: [UInt32] = [0x7a8a52, 0x4a5630, 0xb0c080, 0x3a3226, 0x241e16, 0xd8402a, 0xffd23a]
    private static let hornet: [UInt32] = [0xffd23a, 0xb08a1a, 0xfff6a0, 0x2a2228, 0x18141a, 0x2a2228, 0xffffff]
    private static let forge: [UInt32] = [0x5a5060, 0x342e3c, 0x9a90a8, 0x4a2a1a, 0x2e1a10, 0xff7a2a, 0xffd060]
    private static let phoenix: [UInt32] = [0xe04a2a, 0x9a2a1a, 0xffb08a, 0x5a2a1a, 0x3a1a10, 0xffd23a, 0xfff6c0]

    static let all: [WeaponDef] = [
        // ---------------- Common ----------------
        WeaponDef("service_pistol", "Service Pistol", .gun, .servicePistol, r: 0, dmg: 3, en: 0, cd: 0.32, pal: steel)
            .with { $0.shape = .tracer },
        WeaponDef("hex_pistol", "Hex Pistol", .gun, .hexPistol, r: 0, dmg: 3, en: 0, cd: 0.3, pal: arcane)
            .with { $0.color = 0xd08aff; $0.crit = 10 },
        WeaponDef("rivet_gun", "Rivet Gun", .gun, .rivetGun, r: 0, dmg: 2, en: 0, cd: 0.17, pal: rust)
            .with { $0.color = 0xd0d0d0; $0.inaccuracy = 0.1; $0.bulletSize = 2; $0.shape = .needle },
        WeaponDef("ember_wand", "Ember Wand", .gun, .emberWand, r: 0, dmg: 3, en: 1, cd: 0.33, pal: fire)
            .with { $0.color = 0xff7a2a; $0.effect = .burn; $0.effectChance = 0.25; $0.speed = 440 },
        WeaponDef("rusty_cleaver", "Rusty Cleaver", .melee, .rustyCleaver, r: 0, dmg: 6, en: 0, cd: 0.42, pal: rust)
            .with { $0.range = 62; $0.arc = 2.1; $0.knock = 140 },
        WeaponDef("longbow", "Longbow", .charge, .longbow, r: 0, dmg: 9, en: 0, cd: 0.15, pal: wood)
            .with { $0.chargeTime = 0.7; $0.color = 0xe8e0c8; $0.speed = 700; $0.pierce = 1; $0.bulletSize = 2; $0.shape = .arrow },
        WeaponDef("quick_dagger", "Quick Dagger", .melee, .quickDagger, r: 0, dmg: 4, en: 0, cd: 0.2, pal: steel)
            .with { $0.range = 48; $0.arc = 1.6; $0.knock = 40; $0.crit = 15 },
        WeaponDef("tri_tap", "Tri-Tap Pistol", .gun, .triTap, r: 0, dmg: 2, en: 0, cd: 0.55, pal: gunmetal)
            .with { $0.mech = .burst; $0.burst = 3; $0.burstGap = 0.06; $0.color = 0xffd060; $0.bulletSize = 2
                    $0.shape = .tracer; $0.speed = 640 },
        WeaponDef("clay_sling", "Clay Sling", .gun, .claySling, r: 0, dmg: 5, en: 1, cd: 0.62, pal: wood)
            .with { $0.mech = .lob; $0.explosion = 40; $0.speed = 340; $0.color = 0xc0845a; $0.muzzleFlash = false },
        WeaponDef("hunting_spear", "Hunting Spear", .melee, .huntingSpear, r: 0, dmg: 6, en: 0, cd: 0.45, pal: wood)
            .with { $0.mech = .thrust; $0.range = 92; $0.knock = 90; $0.color = 0xe8e0c8; $0.muzzleFlash = false },
        WeaponDef("scrap_disc", "Scrap Disc", .gun, .scrapDisc, r: 0, dmg: 4, en: 1, cd: 0.5, pal: rust)
            .with { $0.mech = .disc; $0.bounce = 2; $0.speed = 420; $0.color = 0xd0a080; $0.muzzleFlash = false },
        WeaponDef("soap_bubbler", "Soap Bubbler", .gun, .bubbleBlaster, r: 0, dmg: 2, en: 1, cd: 0.55, pal: candy)
            .with { $0.mech = .bubble; $0.speed = 170; $0.life = 2.2; $0.bulletSize = 9; $0.color = 0xffb0e0; $0.knock = 30
                    $0.muzzleFlash = false },
        WeaponDef("brass_blunderbuss", "Brass Blunderbuss", .gun, .brassBlunderbuss, r: 0, dmg: 2, en: 1, cd: 0.7, pal: brass)
            .with { $0.count = 6; $0.spread = 0.8; $0.inaccuracy = 0.08; $0.life = 0.38; $0.knock = 110; $0.color = 0xffd890
                    $0.shape = .pellet; $0.speed = 520 },

        // ---------------- Uncommon ----------------
        WeaponDef("scout_smg", "Scout SMG", .gun, .scoutSmg, r: 1, dmg: 2, en: 1, cd: 0.09, pal: gunmetal)
            .with { $0.inaccuracy = 0.16; $0.bulletSize = 2; $0.energyEvery = 3; $0.shape = .tracer },
        WeaponDef("scattergun", "Scattergun", .gun, .scattergun, r: 1, dmg: 3, en: 2, cd: 0.55, pal: wood)
            .with { $0.count = 5; $0.spread = 0.55; $0.inaccuracy = 0.06; $0.speed = 520; $0.life = 0.5; $0.knock = 90
                    $0.shape = .pellet },
        WeaponDef("marksman", "Marksman Rifle", .gun, .marksman, r: 1, dmg: 7, en: 1, cd: 0.45, pal: wood)
            .with { $0.speed = 820; $0.pierce = 1; $0.inaccuracy = 0.0; $0.crit = 10; $0.shape = .tracer; $0.color = 0xfff2a8 },
        WeaponDef("venom_spitter", "Venom Spitter", .gun, .venomSpitter, r: 1, dmg: 2, en: 1, cd: 0.22, pal: venom)
            .with { $0.color = 0x8aff5a; $0.effect = .poison; $0.effectChance = 0.4; $0.energyEvery = 2; $0.speed = 430
                    $0.shape = .glob },
        WeaponDef("iron_longsword", "Iron Longsword", .melee, .ironLongsword, r: 1, dmg: 8, en: 0, cd: 0.36, pal: steel)
            .with { $0.range = 72; $0.arc = 2.2 },
        WeaponDef("hunters_crossbow", "Hunter's Crossbow", .charge, .huntersCrossbow, r: 1, dmg: 10, en: 1, cd: 0.2, pal: wood)
            .with { $0.chargeTime = 0.55; $0.speed = 760; $0.color = 0xe8e0c8; $0.pierce = 2; $0.bulletSize = 2; $0.shape = .bolt },
        WeaponDef("frost_wand", "Frost Wand", .gun, .frostWand, r: 1, dmg: 3, en: 1, cd: 0.3, pal: frost)
            .with { $0.color = 0x8fe8ff; $0.effect = .freeze; $0.effectChance = 0.35; $0.speed = 460 },
        WeaponDef("duelist_pair", "Duelist Pair", .gun, .duelistPair, r: 1, dmg: 3, en: 1, cd: 0.2, pal: wood)
            .with { $0.mech = .dual; $0.energyEvery = 3; $0.color = 0xfff0c0; $0.shape = .tracer; $0.speed = 620 },
        WeaponDef("triplet_carbine", "Triplet Carbine", .gun, .tripletCarbine, r: 1, dmg: 3, en: 1, cd: 0.55, pal: jungle)
            .with { $0.mech = .burst; $0.burst = 3; $0.burstGap = 0.07; $0.speed = 720; $0.shape = .tracer; $0.color = 0xffe890
                    $0.inaccuracy = 0.03 },
        WeaponDef("drovers_whip", "Drover's Whip", .melee, .droverWhip, r: 1, dmg: 5, en: 0, cd: 0.42, pal: bone)
            .with { $0.mech = .whip; $0.range = 122; $0.knock = 60; $0.color = 0xa05a3a; $0.muzzleFlash = false },
        WeaponDef("frag_lobber", "Frag Lobber", .gun, .fragLobber, r: 1, dmg: 6, en: 2, cd: 0.75, pal: jungle)
            .with { $0.mech = .lob; $0.explosion = 52; $0.fuse = 0.55; $0.speed = 360; $0.color = 0x9ad04a },
        WeaponDef("tripmine_layer", "Tripmine Layer", .gun, .mineLayer, r: 1, dmg: 9, en: 2, cd: 0.6, pal: brass)
            .with { $0.mech = .mine; $0.explosion = 50; $0.maxActive = 6; $0.color = 0xff5a3a; $0.muzzleFlash = false },
        WeaponDef("sporecap_wand", "Sporecap Wand", .gun, .sporeWand, r: 1, dmg: 1, en: 2, cd: 0.8, pal: plum)
            .with { $0.mech = .cloud; $0.zone = 40; $0.speed = 300; $0.life = 0.7; $0.color = 0xa8f070; $0.effect = .poison
                    $0.effectChance = 1; $0.bulletSize = 4 },
        WeaponDef("weed_burner", "Weed Burner", .gun, .weedBurner, r: 1, dmg: 1, en: 1, cd: 0.09, pal: jungle)
            .with { $0.mech = .flame; $0.energyEvery = 5; $0.life = 0.4; $0.speed = 300; $0.effect = .burn; $0.effectChance = 0.25
                    $0.spread = 0.22; $0.color = 0xffb03a; $0.knock = 6 },
        WeaponDef("iron_javelin", "Iron Javelin", .charge, .ironJavelin, r: 1, dmg: 14, en: 1, cd: 0.25, pal: steel)
            .with { $0.mech = .javelin; $0.chargeTime = 0.6; $0.speed = 640; $0.knock = 160; $0.color = 0xe0e8f0 },
        WeaponDef("bearded_axe", "Bearded Axe", .melee, .beardedAxe, r: 1, dmg: 10, en: 0, cd: 0.5, pal: steel)
            .with { $0.range = 70; $0.arc = 2.4; $0.knock = 170; $0.crit = 5 },

        // ---------------- Rare ----------------
        WeaponDef("frost_repeater", "Frost Repeater", .gun, .frostRepeater, r: 2, dmg: 3, en: 1, cd: 0.18, pal: frost)
            .with { $0.color = 0x8fe8ff; $0.effect = .freeze; $0.effectChance = 0.3; $0.energyEvery = 2; $0.shape = .tracer },
        WeaponDef("ricochet_carbine", "Ricochet Carbine", .gun, .ricochetCarbine, r: 2, dmg: 4, en: 1, cd: 0.25, pal: gold)
            .with { $0.bounce = 2; $0.color = 0xffb04a; $0.life = 2.0 },
        WeaponDef("thunder_cannon", "Thunder Cannon", .gun, .thunderCannon, r: 2, dmg: 7, en: 3, cd: 0.7, pal: steel)
            .with { $0.explosion = 64; $0.speed = 380; $0.bulletSize = 4; $0.color = 0xffd23a; $0.inaccuracy = 0.02; $0.shape = .shell },
        WeaponDef("pulse_laser", "Pulse Laser", .laser, .pulseLaser, r: 2, dmg: 6, en: 3, cd: 0.5, pal: frost)
            .with { $0.color = 0x5ae0ff; $0.range = 620 },
        WeaponDef("frost_halberd", "Frost Halberd", .melee, .frostHalberd, r: 2, dmg: 9, en: 0, cd: 0.45, pal: frost)
            .with { $0.range = 92; $0.arc = 1.6; $0.effect = .freeze; $0.effectChance = 0.5 },
        WeaponDef("twin_fang", "Twin Fang", .gun, .twinFang, r: 2, dmg: 4, en: 1, cd: 0.14, pal: gold)
            .with { $0.mech = .dual; $0.energyEvery = 2; $0.color = 0xffe066; $0.shape = .tracer; $0.speed = 640 },
        WeaponDef("longshot", "Longshot", .gun, .longshot, r: 2, dmg: 14, en: 2, cd: 0.8, pal: gunmetal)
            .with { $0.speed = 1100; $0.pierce = 3; $0.inaccuracy = 0; $0.crit = 20; $0.color = 0xfff2a8; $0.life = 1.0; $0.shape = .tracer },
        WeaponDef("moonrang", "Moonrang", .gun, .moonrang, r: 2, dmg: 6, en: 1, cd: 0.5, pal: frost)
            .with { $0.boomerang = true; $0.speed = 420; $0.inaccuracy = 0; $0.knock = 70; $0.muzzleFlash = false },
        WeaponDef("storm_rod", "Storm Rod", .lightning, .stormRod, r: 2, dmg: 5, en: 2, cd: 0.42, pal: storm)
            .with { $0.count = 3; $0.range = 320; $0.color = 0x8fe8ff },
        WeaponDef("rotary_hailer", "Rotary Hailer", .gun, .rotaryHailer, r: 2, dmg: 2, en: 1, cd: 0.06, pal: steel)
            .with { $0.mech = .spinup; $0.spinSlow = 4; $0.spinTime = 1.0; $0.energyEvery = 4; $0.inaccuracy = 0.14
                    $0.bulletSize = 2; $0.color = 0xffe8a0; $0.shape = .tracer },
        WeaponDef("rime_projector", "Rime Projector", .laser, .rimeProjector, r: 2, dmg: 2, en: 1, cd: 0.12, pal: glacier)
            .with { $0.mech = .beam; $0.energyEvery = 4; $0.range = 300; $0.effect = .freeze; $0.effectChance = 0.12
                    $0.color = 0x9ff0ff; $0.beamWidth = 6; $0.knock = 4 },
        WeaponDef("glue_bomber", "Glue Bomber", .gun, .glueBomber, r: 2, dmg: 10, en: 2, cd: 0.7, pal: toxic)
            .with { $0.mech = .sticky; $0.explosion = 52; $0.fuse = 1.0; $0.speed = 420; $0.color = 0xb0ff5a },
        WeaponDef("ripper_star", "Ripper Star", .gun, .ripperStar, r: 2, dmg: 6, en: 1, cd: 0.42, pal: steel)
            .with { $0.mech = .disc; $0.bounce = 4; $0.speed = 480; $0.color = 0xe0e8f0; $0.muzzleFlash = false },
        WeaponDef("wisp_lantern", "Wisp Lantern", .gun, .wispLantern, r: 2, dmg: 6, en: 1, cd: 0.45, pal: aurora)
            .with { $0.mech = .orbit; $0.maxActive = 4; $0.color = 0x9affe8; $0.speed = 520; $0.muzzleFlash = false },
        WeaponDef("coil_pistol", "Coil Pistol", .gun, .coilPistol, r: 2, dmg: 3, en: 2, cd: 0.6, pal: copper)
            .with { $0.mech = .tesla; $0.speed = 220; $0.life = 1.6; $0.zone = 110; $0.count = 2; $0.color = 0x7ef0ff },
        WeaponDef("grapple_chain", "Grapple Chain", .melee, .grappleChain, r: 2, dmg: 7, en: 0, cd: 0.55, pal: steel)
            .with { $0.mech = .whip; $0.range = 140; $0.knock = -220; $0.color = 0xb8c2d0; $0.muzzleFlash = false },
        WeaponDef("splinter_gun", "Splinter Gun", .gun, .splinterGun, r: 2, dmg: 5, en: 2, cd: 0.6, pal: obsidian)
            .with { $0.mech = .split; $0.splitCount = 6; $0.speed = 520; $0.color = 0xff6a8a; $0.bulletSize = 4; $0.shape = .shell },
        WeaponDef("coral_pike", "Coral Pike", .melee, .coralPike, r: 2, dmg: 10, en: 0, cd: 0.42, pal: jade)
            .with { $0.mech = .thrust; $0.range = 108; $0.knock = 120; $0.beamWidth = 22; $0.color = 0x8affd0; $0.muzzleFlash = false },
        WeaponDef("clockwork_repeater", "Clockwork Repeater", .gun, .clockworkRepeater, r: 2, dmg: 5, en: 1, cd: 0.65, pal: brass)
            .with { $0.mech = .burst; $0.burst = 3; $0.burstGap = 0.09; $0.speed = 720; $0.pierce = 1; $0.color = 0xe8e0c8
                    $0.shape = .bolt; $0.inaccuracy = 0.02; $0.muzzleFlash = false },
        WeaponDef("morningstar", "Morningstar", .melee, .morningstar, r: 2, dmg: 12, en: 0, cd: 0.55, pal: gunmetal)
            .with { $0.range = 70; $0.arc = 2.6; $0.knock = 200; $0.crit = 10 },

        // ---------------- Epic ----------------
        WeaponDef("seeker_swarm", "Seeker Swarm", .gun, .seekerSwarm, r: 3, dmg: 3, en: 3, cd: 0.45, pal: arcane)
            .with { $0.count = 4; $0.spread = 0.9; $0.homing = 6; $0.speed = 360; $0.color = 0xff7af0; $0.life = 2.2 },
        WeaponDef("starfall_staff", "Starfall Staff", .gun, .starfallStaff, r: 3, dmg: 5, en: 2, cd: 0.3, pal: gold)
            .with { $0.count = 3; $0.spread = 0.25; $0.bounce = 1; $0.color = 0xfff6a0; $0.shape = .star },
        WeaponDef("dragons_breath", "Dragon's Breath", .gun, .dragonsBreath, r: 3, dmg: 2, en: 1, cd: 0.07, pal: fire)
            .with { $0.mech = .flame; $0.energyEvery = 4; $0.effect = .burn; $0.effectChance = 0.4; $0.life = 0.55
                    $0.speed = 330; $0.spread = 0.26; $0.color = 0xff8a2a; $0.knock = 8 },
        WeaponDef("gatling_grinder", "Gatling Grinder", .gun, .gatlingGrinder, r: 3, dmg: 3, en: 1, cd: 0.05, pal: gunmetal)
            .with { $0.mech = .spinup; $0.spinSlow = 5; $0.spinTime = 1.4; $0.energyEvery = 3; $0.inaccuracy = 0.18
                    $0.bulletSize = 2; $0.color = 0xffd060; $0.shape = .tracer },
        WeaponDef("blazing_katana", "Blazing Katana", .melee, .blazingKatana, r: 3, dmg: 9, en: 0, cd: 0.28, pal: fire)
            .with { $0.range = 80; $0.effect = .burn; $0.effectChance = 0.5; $0.wave = true; $0.color = 0xff7a2a },
        WeaponDef("titan_hammer", "Titan Hammer", .melee, .titanHammer, r: 3, dmg: 16, en: 0, cd: 0.75, pal: steel)
            .with { $0.range = 82; $0.arc = 2.4; $0.knock = 260; $0.explosion = 50 },
        WeaponDef("storm_crossbow", "Storm Crossbow", .charge, .stormCrossbow, r: 3, dmg: 8, en: 2, cd: 0.2, pal: frost)
            .with { $0.chargeTime = 0.6; $0.count = 3; $0.spread = 0.3; $0.explosion = 40; $0.speed = 700; $0.color = 0x8fe8ff
                    $0.shape = .bolt },
        WeaponDef("hornet_pod", "Hornet Pod", .gun, .hornetPod, r: 3, dmg: 6, en: 2, cd: 0.55, pal: hornet)
            .with { $0.mech = .rocket; $0.count = 2; $0.spread = 0.5; $0.explosion = 40; $0.homing = 7; $0.speed = 520
                    $0.life = 2.0; $0.color = 0xff8a4a },
        WeaponDef("siege_mortar", "Siege Mortar", .gun, .siegeMortar, r: 3, dmg: 10, en: 3, cd: 0.9, pal: steel)
            .with { $0.mech = .lob; $0.explosion = 64; $0.splitCount = 5; $0.speed = 380; $0.color = 0xffd23a },
        WeaponDef("arc_lance", "Arc Lance", .charge, .arcLance, r: 3, dmg: 18, en: 3, cd: 0.3, pal: storm)
            .with { $0.mech = .chargeBeam; $0.chargeTime = 0.8; $0.color = 0x7ef0ff; $0.range = 640; $0.beamWidth = 18; $0.knock = 120 },
        WeaponDef("plague_censer", "Plague Censer", .gun, .plagueCenser, r: 3, dmg: 2, en: 3, cd: 0.9, pal: venom)
            .with { $0.mech = .lob; $0.zone = 58; $0.life = 4; $0.speed = 320; $0.color = 0x9aff5a; $0.effect = .poison
                    $0.effectChance = 1; $0.muzzleFlash = false },
        WeaponDef("serpent_lash", "Serpent Lash", .melee, .serpentLash, r: 3, dmg: 8, en: 0, cd: 0.4, pal: venom)
            .with { $0.mech = .whip; $0.range = 132; $0.knock = 70; $0.effect = .poison; $0.effectChance = 0.6; $0.color = 0x7ad85a
                    $0.muzzleFlash = false },
        WeaponDef("sunspear", "Sunspear", .melee, .sunspear, r: 3, dmg: 14, en: 0, cd: 0.42, pal: solar)
            .with { $0.mech = .thrust; $0.range = 120; $0.knock = 110; $0.effect = .burn; $0.effectChance = 0.5; $0.wave = true
                    $0.color = 0xffd060; $0.muzzleFlash = false },
        WeaponDef("hailstorm_rifle", "Hailstorm Rifle", .gun, .hailRifle, r: 3, dmg: 5, en: 2, cd: 0.62, pal: storm)
            .with { $0.mech = .burst; $0.burst = 4; $0.burstGap = 0.06; $0.speed = 820; $0.effect = .freeze; $0.effectChance = 0.15
                    $0.shape = .tracer; $0.color = 0xc8f0ff; $0.inaccuracy = 0.03 },
        WeaponDef("wind_glaive", "Wind Glaive", .gun, .windGlaive, r: 3, dmg: 9, en: 1, cd: 0.5, pal: jade)
            .with { $0.boomerang = true; $0.curve = 3.4; $0.speed = 440; $0.knock = 80; $0.inaccuracy = 0; $0.muzzleFlash = false },
        WeaponDef("fencers_rapier", "Fencer's Rapier", .melee, .fencerRapier, r: 3, dmg: 7, en: 0, cd: 0.18, pal: gold)
            .with { $0.mech = .thrust; $0.range = 104; $0.crit = 25; $0.beamWidth = 7; $0.knock = 50; $0.color = 0xfff6c0
                    $0.muzzleFlash = false },

        // ---------------- Legendary ----------------
        WeaponDef("prism_beam", "Prism Beam", .laser, .prismBeam, r: 4, dmg: 10, en: 4, cd: 0.4, pal: arcane)
            .with { $0.mech = .prism; $0.bounce = 3; $0.color = 0xff6ae8; $0.range = 900 },
        WeaponDef("doomsday", "Doomsday Launcher", .gun, .doomsday, r: 4, dmg: 16, en: 6, cd: 1.0, pal: gunmetal)
            .with { $0.mech = .rocket; $0.explosion = 105; $0.speed = 560; $0.bulletSize = 5; $0.color = 0xff5a3a; $0.life = 2.2 },
        WeaponDef("void_repeater", "Void Repeater", .gun, .voidRepeater, r: 4, dmg: 4, en: 2, cd: 0.12, pal: abyss)
            .with { $0.pierce = 3; $0.homing = 2.5; $0.color = 0xa05aff; $0.energyEvery = 2; $0.shape = .tracer },
        WeaponDef("nebula_shotgun", "Nebula Shotgun", .gun, .nebulaShotgun, r: 4, dmg: 4, en: 4, cd: 0.5, pal: arcane)
            .with { $0.count = 9; $0.spread = 0.75; $0.bounce = 1; $0.life = 0.8; $0.color = 0xd08aff; $0.shape = .pellet },
        WeaponDef("eclipse_scythe", "Eclipse Scythe", .melee, .eclipseScythe, r: 4, dmg: 15, en: 0, cd: 0.45, pal: arcane)
            .with { $0.range = 96; $0.arc = 3.4; $0.wave = true; $0.color = 0xc77dff },
        WeaponDef("tempest_coil", "Tempest Coil", .lightning, .tempestCoil, r: 4, dmg: 7, en: 3, cd: 0.35, pal: gold)
            .with { $0.count = 6; $0.range = 380; $0.color = 0xfff27a; $0.effect = .freeze; $0.effectChance = 0.2 },
        WeaponDef("sunlance", "Sunlance Projector", .laser, .sunlance, r: 4, dmg: 3, en: 1, cd: 0.1, pal: solar)
            .with { $0.mech = .beam; $0.energyEvery = 3; $0.range = 520; $0.effect = .burn; $0.effectChance = 0.1
                    $0.color = 0xffd060; $0.beamWidth = 10; $0.knock = 6 },
        WeaponDef("halo_of_blades", "Halo of Blades", .gun, .haloRing, r: 4, dmg: 9, en: 1, cd: 0.35, pal: gold)
            .with { $0.mech = .orbit; $0.maxActive = 6; $0.color = 0xfff27a; $0.speed = 600; $0.muzzleFlash = false },
        WeaponDef("skyfall_scepter", "Skyfall Scepter", .lightning, .skyfallScepter, r: 4, dmg: 12, en: 3, cd: 0.55, pal: storm)
            .with { $0.mech = .smite; $0.count = 3; $0.range = 360; $0.explosion = 36; $0.color = 0x9ad8ff },
        WeaponDef("comet_javelin", "Comet Javelin", .charge, .cometJavelin, r: 4, dmg: 24, en: 2, cd: 0.25, pal: solar)
            .with { $0.mech = .javelin; $0.chargeTime = 0.65; $0.explosion = 70; $0.effect = .burn; $0.effectChance = 0.6
                    $0.speed = 720; $0.knock = 120; $0.color = 0xffb03a },
        WeaponDef("twin_moon_discs", "Twin Moon Discs", .gun, .twinMoons, r: 4, dmg: 9, en: 2, cd: 0.4, pal: abyss)
            .with { $0.mech = .disc; $0.count = 2; $0.spread = 0.35; $0.bounce = 5; $0.speed = 500; $0.color = 0xb05aff
                    $0.muzzleFlash = false },
        WeaponDef("gemini_blasters", "Gemini Blasters", .gun, .geminiBlasters, r: 4, dmg: 6, en: 1, cd: 0.12, pal: aurora)
            .with { $0.mech = .dual; $0.homing = 3; $0.energyEvery = 2; $0.color = 0x9affe8; $0.speed = 600 },
        WeaponDef("cluster_charges", "Cluster Charges", .gun, .clusterCharges, r: 4, dmg: 14, en: 3, cd: 0.45, pal: military)
            .with { $0.mech = .mine; $0.explosion = 60; $0.splitCount = 4; $0.maxActive = 8; $0.color = 0xffd23a
                    $0.muzzleFlash = false },
        WeaponDef("storm_globe", "Storm Globe", .gun, .stormGlobe, r: 4, dmg: 5, en: 3, cd: 0.55, pal: abyss)
            .with { $0.mech = .tesla; $0.speed = 180; $0.life = 2.4; $0.zone = 150; $0.count = 3; $0.color = 0xb08aff },
        WeaponDef("sunpiercer", "Sunpiercer", .charge, .sunpiercer, r: 4, dmg: 16, en: 2, cd: 0.15, pal: solar)
            .with { $0.chargeTime = 0.6; $0.count = 3; $0.spread = 0.22; $0.homing = 4; $0.pierce = 2; $0.speed = 820
                    $0.effect = .burn; $0.effectChance = 0.3; $0.color = 0xfff0b0; $0.bulletSize = 2; $0.shape = .arrow },

        // ---------------- Mythic ----------------
        WeaponDef("celestial_railgun", "Celestial Railgun", .laser, .celestialRailgun, r: 5, dmg: 28, en: 7, cd: 0.85, pal: gold)
            .with { $0.color = 0xfff6a0; $0.range = 900; $0.beamWidth = 14 },
        WeaponDef("worldsplitter", "Worldsplitter", .melee, .worldsplitter, r: 5, dmg: 22, en: 0, cd: 0.38, pal: gold)
            .with { $0.range = 92; $0.arc = 2.6; $0.wave = true; $0.color = 0xffe066; $0.knock = 180 },
        WeaponDef("solar_rang", "Solar Rang", .gun, .solarRang, r: 5, dmg: 12, en: 2, cd: 0.45, pal: fire)
            .with { $0.boomerang = true; $0.count = 3; $0.spread = 0.5; $0.speed = 460; $0.effect = .burn; $0.effectChance = 0.5
                    $0.muzzleFlash = false },
        WeaponDef("singularity_engine", "Singularity Engine", .gun, .singularity, r: 5, dmg: 6, en: 5, cd: 1.1, pal: abyss)
            .with { $0.mech = .vortex; $0.zone = 110; $0.speed = 260; $0.life = 2.2; $0.explosion = 84; $0.color = 0xb05aff },
        WeaponDef("starforge_minigun", "Starforge Minigun", .gun, .starforgeMinigun, r: 5, dmg: 4, en: 1, cd: 0.045, pal: forge)
            .with { $0.mech = .spinup; $0.spinSlow = 5; $0.spinTime = 1.2; $0.energyEvery = 3; $0.inaccuracy = 0.15; $0.pierce = 2
                    $0.effect = .burn; $0.effectChance = 0.15; $0.color = 0xffd060; $0.shape = .tracer; $0.speed = 700 },
        WeaponDef("phoenix_torrent", "Phoenix Torrent", .gun, .phoenixTorrent, r: 5, dmg: 3, en: 1, cd: 0.06, pal: phoenix)
            .with { $0.mech = .flame; $0.energyEvery = 3; $0.effect = .burn; $0.effectChance = 0.6; $0.life = 0.7; $0.speed = 380
                    $0.spread = 0.34; $0.count = 2; $0.color = 0xffd060; $0.knock = 10; $0.bulletSize = 5 },
        WeaponDef("nova_mortar", "Nova Mortar", .gun, .novaMortar, r: 5, dmg: 18, en: 5, cd: 1.0, pal: solar)
            .with { $0.mech = .lob; $0.explosion = 90; $0.splitCount = 6; $0.speed = 400; $0.effect = .burn; $0.effectChance = 1
                    $0.color = 0xfff27a },
        WeaponDef("hydra_pods", "Hydra Pods", .gun, .hydraPods, r: 5, dmg: 7, en: 4, cd: 0.5, pal: obsidian)
            .with { $0.mech = .rocket; $0.count = 3; $0.spread = 0.7; $0.homing = 8; $0.explosion = 46; $0.speed = 560
                    $0.life = 2.2; $0.color = 0xff4a6a },
        WeaponDef("rift_ray", "Rift Ray", .laser, .riftRay, r: 5, dmg: 5, en: 1, cd: 0.1, pal: abyss)
            .with { $0.mech = .beam; $0.energyEvery = 2; $0.range = 700; $0.beamWidth = 14; $0.crit = 10; $0.color = 0xb05aff
                    $0.knock = 10 },
        WeaponDef("aurora_lash", "Aurora Lash", .melee, .auroraLash, r: 5, dmg: 16, en: 0, cd: 0.36, pal: aurora)
            .with { $0.mech = .whip; $0.range = 160; $0.knock = 90; $0.effect = .freeze; $0.effectChance = 0.3; $0.color = 0x9affe8
                    $0.wave = true; $0.muzzleFlash = false },
    ]

    static func get(_ id: String) -> WeaponDef { all.first { $0.id == id } ?? all[0] }

    /// Weighted random weapon; deeper floors favour higher rarity. `excluding`: sealed weapons (see Codex).
    static func random<G: RandomNumberGenerator>(depth: Int, minRarity: Int = 0, excluding: Set<String> = [],
                                                 using g: inout G) -> WeaponDef {
        let d = Double(depth)
        let weights: [Double] = [26, 30, 22 + d, 10 + d * 1.2, 3 + d * 0.6, 0.6 + d * 0.3]
        var pool: [(WeaponDef, Double)] = []
        for w in all where w.rarity >= minRarity && !excluding.contains(w.id) { pool.append((w, weights[w.rarity])) }
        let total = pool.reduce(0) { $0 + $1.1 }
        var roll = Double.random(in: 0..<total, using: &g)
        for (w, wt) in pool {
            roll -= wt
            if roll <= 0 { return w }
        }
        return pool.last!.0
    }
}
