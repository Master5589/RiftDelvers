import SpriteKit

// Weapon sprites live in WeaponIcons.swift (generated from WeaponArt.txt). This file holds the hand sprite,
// legacy template names and the small original effect / projectile textures used when firing.
extension Sprites {
    static var pistol: [String] { WeaponIcon.pistol.rows }
    static var smg: [String] { WeaponIcon.smg.rows }
    static var shotgun: [String] { WeaponIcon.shotgun.rows }
    static var rifle: [String] { WeaponIcon.rifle.rows }
    static var sniper: [String] { WeaponIcon.sniper.rows }
    static var launcher: [String] { WeaponIcon.launcher.rows }
    static var laserGun: [String] { WeaponIcon.laser.rows }
    static var staff: [String] { WeaponIcon.staff.rows }
    static var wand: [String] { WeaponIcon.wand.rows }
    static var bow: [String] { WeaponIcon.bow.rows }
    static var crossbow: [String] { WeaponIcon.crossbow.rows }
    static var sword: [String] { WeaponIcon.sword.rows }
    static var katana: [String] { WeaponIcon.katana.rows }
    static var dagger: [String] { WeaponIcon.dagger.rows }
    static var cleaver: [String] { WeaponIcon.cleaver.rows }
    static var hammer: [String] { WeaponIcon.hammer.rows }
    static var halberd: [String] { WeaponIcon.halberd.rows }
    static var scythe: [String] { WeaponIcon.scythe.rows }
    static var gatling: [String] { WeaponIcon.gatling.rows }
    static var boomerang: [String] { WeaponIcon.boomerang.rows }
    static var rod: [String] { WeaponIcon.rod.rows }

    static let hand: [String] = [
        ".kk.",
        "kssk",
        "kssk",
        ".kk.",
    ]
}

/// Effect and projectile textures for weapons. `c` = shot colour, `l` = light tint, `w` = white core.
enum WeaponFX {
    private static func shotPal(_ color: UInt32) -> [Character: UInt32] {
        ["c": color, "l": lighten(color, 0.55), "w": 0xffffff, "d": darken(color, 0.35),
         "k": 0x0d0b14, "M": 0xb8c2d0, "m": 0x6e7688, "h": 0xf0f6ff, "s": 0xd8c8a0, "G": 0x8a5a34]
    }

    /// Cone-shaped muzzle flash pointing along +x.
    static func flash(_ color: UInt32) -> SKTexture {
        PixelArt.texture("fx_flash\(color)", [
            "...cc...",
            ".ccllc.c",
            "cllwwllc",
            ".ccllc.c",
            "...cc...",
        ], shotPal(color))
    }

    /// Ring-shaped sparkle for energy weapons.
    static func sparkle(_ color: UInt32) -> SKTexture {
        PixelArt.texture("fx_spark\(color)", [
            "..c..",
            ".clc.",
            "clwlc",
            ".clc.",
            "..c..",
        ], shotPal(color))
    }

    static let casing: SKTexture = PixelArt.texture("fx_casing", ["hMm"], ["h": 0xfff0a0, "M": 0xe0b040, "m": 0x9a7020])
    static let shellCasing: SKTexture = PixelArt.texture("fx_shell", ["hRRb", "RRRb"],
                                                         ["h": 0xff9a8a, "R": 0xd03a3a, "b": 0xe0b040])

    static func shot(_ shape: ShotShape, color: UInt32, size: Int) -> SKTexture? {
        let p = shotPal(color)
        switch shape {
        case .glob: return nil
        // Player shots are pale streaks along their path; enemy shots are round, outlined and hot-coloured
        // (see makeBullet), so shape alone says which is which.
        case .round:
            let pale = shotPal(lighten(color, 0.3))
            return size >= 3
                ? PixelArt.texture("fx_streak3_\(color)", [".cclll.", "ccllwww", ".cclll."], pale)
                : PixelArt.texture("fx_streak2_\(color)", ["ccllww", "ccllww"], pale)
        case .pellet: return PixelArt.texture("fx_pellet_\(color)", ["cllw", "cllw"], shotPal(lighten(color, 0.3)))
        case .tracer:
            return size >= 3
                ? PixelArt.texture("fx_tracer3_\(color)", [".ccll..", "cclwwwl", ".ccll.."], p)
                : PixelArt.texture("fx_tracer2_\(color)", ["ccllww", "ccllww"], p)
        case .needle: return PixelArt.texture("fx_needle", ["m....", "mmMMh", "m...."], p)
        case .arrow:
            return PixelArt.texture("fx_arrow\(color)", ["cc.......h.", ".csssssssMh", "cc.......h."], p)
        case .bolt: return PixelArt.texture("fx_bolt\(color)", ["c.....h.", "cGGGGGMh", "c.....h."], p)
        case .star: return PixelArt.texture("fx_star\(color)", ["..c..", ".clc.", "clwlc", ".clc.", "..c.."], p)
        case .shell:
            return PixelArt.texture("fx_ball\(color)", [".kkkk.", "kllcck", "klccdk", "kccddk", "kcdddk", ".kkkk."], p)
        }
    }

    static func rocket(_ color: UInt32) -> SKTexture {
        PixelArt.texture("fx_rocket\(color)", [
            "kk.......",
            "dckkkkk..",
            ".kmhhhhck",
            ".kmMMMMlc",
            ".kmmmmmck",
            "dckkkkk..",
            "kk.......",
        ], shotPal(color))
    }

    static func mine(_ color: UInt32) -> SKTexture {
        PixelArt.texture("fx_mine\(color)", [
            "..kkkkk..",
            ".khhMMmk.",
            "khMMMMMmk",
            "khMMcMMmk",
            "kMMclcMmk",
            "kmMMcMMmk",
            "kmmMMMmmk",
            ".kmmmmmk.",
            "..kkkkk..",
        ], shotPal(color))
    }

    static func goo(_ color: UInt32) -> SKTexture {
        PixelArt.texture("fx_goo\(color)", [
            "..kkk..",
            ".kllck.",
            "klwccck",
            "kccccdk",
            "kcccddk",
            ".kdddk.",
            "..kkk..",
        ], shotPal(color))
    }

    /// Soap-bubble style ring with a glint, radius in texture pixels.
    static func bubble(radius r: Int, color: UInt32) -> SKTexture {
        let d = r * 2 + 1
        return PixelArt.custom("fx_bubble\(r)_\(color)", size: CGSize(width: d, height: d)) { c in
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    var col: UIColor?
                    if dist <= Double(r) + 0.3 {
                        if dist > Double(r) - 1 { col = UIColor(hex: color, alpha: 0.95) }
                        else if dx < -1 && dy < -1 && dist > Double(r) - 3 && dist < Double(r) - 1.5 { col = .white }
                        else { col = UIColor(hex: lighten(color, 0.5), alpha: 0.22) }
                    }
                    if let col { c.setFillColor(col.cgColor); c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }
}
