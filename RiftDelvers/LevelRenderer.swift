import SpriteKit
import UIKit

/// Bakes the tile grid into large nearest-filtered chunk textures.
/// 3/4 view: north-facing walls show a 24px brick face under a thin cap (the upper 8px reach into the tile above),
/// side / south walls are flat caps with a lit lip toward the room and a short outer face below.
/// Floors are calm 16px slabs with sparse biome details, crisp two-step contact shadows and rugs in special rooms.
enum LevelRenderer {
    struct Palette {
        let floorA: UInt32, floorB: UInt32, floorHi: UInt32, grout: UInt32, speck: UInt32
        let face: UInt32, faceHi: UInt32, mortar: UInt32, faceBase: UInt32
        let top: UInt32, topHi: UInt32, rim: UInt32
        let carpet: UInt32, carpetHi: UInt32, trim: UInt32
        let accent: UInt32, accentHi: UInt32
        let torch: UInt32
        var floorC: UInt32 = 0
        var faceLo: UInt32 = 0
        var carpetLo: UInt32 = 0
    }

    struct TileSet {
        let floors: [UIImage]
        let decor: [UIImage]
        let carpet: UIImage
        let faces: [UIImage]
        let top: UIImage
    }

    static func palette(_ biome: Int) -> Palette {
        switch Biome.art(biome) {   // TEMP: the ruins and spire borrow base art until they have their own
        case Biome.grotto:   // Sunken Grotto: wet teal stone, glowing algae, tide pools
            return Palette(floorA: 0x1f3a3c, floorB: 0x223f41, floorHi: 0x34595a, grout: 0x132627, speck: 0x7ff0e0,
                           face: 0x3a6466, faceHi: 0x5a8a86, mortar: 0x1f3a3c, faceBase: 0x142a2c,
                           top: 0x24403f, topHi: 0x376060, rim: 0x8ad8cc,
                           carpet: 0x2a4a7a, carpetHi: 0x355a90, trim: 0xe8d27a,
                           accent: 0x4ad8c8, accentHi: 0xb0fff4, torch: 0x5affd8,
                           floorC: 0x1d3638, faceLo: 0x2e5254, carpetLo: 0x1c3358)
        case 1:   // Frost Hollow: pale icy blue slabs, blue-grey ice brick
            return Palette(floorA: 0x34465c, floorB: 0x374a61, floorHi: 0x4b6280, grout: 0x26344a, speck: 0xf4fbff,
                           face: 0x55799e, faceHi: 0x7fa3c7, mortar: 0x344f70, faceBase: 0x2a3f5c,
                           top: 0x3b5576, topHi: 0x55739a, rim: 0xb4dcf8,
                           carpet: 0x2f4f8f, carpetHi: 0x3f63a6, trim: 0xd8ecff,
                           accent: 0xe8fbff, accentHi: 0x8fe8ff, torch: 0x5ab0ff,
                           floorC: 0x314257, faceLo: 0x46678b, carpetLo: 0x1f3566)
        case 2:   // Ember Forge: dark basalt with lava seams
            return Palette(floorA: 0x2a2324, floorB: 0x2e2627, floorHi: 0x3d3233, grout: 0x181213, speck: 0xff7a2a,
                           face: 0x5a3c34, faceHi: 0x7a5244, mortar: 0x2e1c18, faceBase: 0x1f1210,
                           top: 0x33252a, topHi: 0x4a3538, rim: 0xc07050,
                           carpet: 0x6e1c22, carpetHi: 0x86262b, trim: 0xe8b84a,
                           accent: 0xff6a2a, accentHi: 0xffd23a, torch: 0xff7a2a,
                           floorC: 0x272021, faceLo: 0x4a302a, carpetLo: 0x4a1016)
        case 3:   // Rift Core: deep violet tiles, glowing runes
            return Palette(floorA: 0x2a2444, floorB: 0x2e2749, floorHi: 0x3e3563, grout: 0x1a1530, speck: 0xb48aff,
                           face: 0x4c3d76, faceHi: 0x6a5a9e, mortar: 0x2a2048, faceBase: 0x1c1434,
                           top: 0x2d2450, topHi: 0x433670, rim: 0xa58ee8,
                           carpet: 0x55276f, carpetHi: 0x6a338a, trim: 0xf0a0ff,
                           accent: 0xd08aff, accentHi: 0xffffff, torch: 0xb07dff,
                           floorC: 0x27213f, faceLo: 0x3e3163, carpetLo: 0x3a1650)
        default:  // Mossy Crypt: green-grey stone, mossy bricks
            return Palette(floorA: 0x3a4438, floorB: 0x3e483c, floorHi: 0x4d5a47, grout: 0x293128, speck: 0x7aa85a,
                           face: 0x6a6555, faceHi: 0x8a836b, mortar: 0x3c382e, faceBase: 0x29261f,
                           top: 0x3c4035, topHi: 0x555a49, rim: 0xa49c7e,
                           carpet: 0x7c2828, carpetHi: 0x933331, trim: 0xe8bf4a,
                           accent: 0x5f9a42, accentHi: 0x92cf62, torch: 0xffa040,
                           floorC: 0x374035, faceLo: 0x5a5547, carpetLo: 0x561a1c)
        }
    }

    private static var tileCache: [Int: TileSet] = [:]
    private static let ink: UInt32 = 0x0d0b14

    // MARK: - Drawing helpers (tile-local, origin top-left)

    private struct Pen {
        let c: CGContext
        let ox: Int, oy: Int
        func px(_ col: UInt32, _ x: Int, _ y: Int, _ w: Int = 1, _ h: Int = 1, _ a: CGFloat = 1) {
            guard w > 0, h > 0 else { return }
            c.setFillColor(UIColor(hex: col, alpha: a).cgColor)
            c.fill(CGRect(x: ox + x, y: oy + y, width: w, height: h))
        }
    }

    private static func img(_ draw: (Pen) -> Void) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16), format: fmt).image { draw(Pen(c: $0.cgContext, ox: 0, oy: 0)) }
    }

    // MARK: - Floors

    /// Number of floor variants; the first three are plain slabs in three close tones.
    private static let floorVariants = 7

    /// Weighted floor variant for a tile hash (also used by the menu backdrop).
    static func floorVariant(_ h: UInt32) -> Int {
        switch h % 100 {
        case 0..<36: return 0
        case 36..<62: return 1
        case 62..<78: return 2
        case 78..<83: return 3
        case 83..<93: return 4
        case 93..<97: return 5
        default: return 6
        }
    }

    private static func drawFloor(_ p: Pen, _ v: Int, _ pal: Palette, _ biome: Int) {
        let tones = [pal.floorA, pal.floorB, pal.floorC]
        let base = v < 3 ? tones[v] : tones[v % 2]
        p.px(base, 0, 0, 16, 16)
        // bevel: lit top / left edges, grout on bottom / right
        // kept soft: floors are mid-dark and quiet so the characters on them read first
        p.px(pal.floorHi, 0, 0, 15, 1, 0.3)
        p.px(pal.floorHi, 0, 1, 1, 14, 0.2)
        p.px(pal.grout, 1, 14, 14, 1, 0.2)
        p.px(pal.grout, 0, 15, 16, 1, 0.6)
        p.px(pal.grout, 15, 0, 1, 16, 0.6)
        switch v {
        case 3:   // hairline crack running in from the edge
            p.px(pal.grout, 0, 9, 3, 1); p.px(pal.grout, 3, 8, 2, 1); p.px(pal.grout, 5, 7, 1, 1); p.px(pal.grout, 6, 6, 2, 1)
            p.px(pal.floorHi, 1, 10, 2, 1, 0.45); p.px(pal.floorHi, 4, 9, 1, 1, 0.45); p.px(pal.floorHi, 6, 7, 2, 1, 0.45)
        case 4:   // split slab: two half stones
            p.px(pal.grout, 0, 7, 15, 1)
            p.px(pal.floorHi, 0, 8, 15, 1, 0.45)
            p.px(pal.grout, 1, 6, 14, 1, 0.22)
        case 5, 6:
            drawFloorDetail(p, v, pal, biome)
        default:
            break
        }
    }

    private static func drawFloorDetail(_ p: Pen, _ v: Int, _ pal: Palette, _ biome: Int) {
        switch Biome.art(biome) {   // TEMP: the ruins and spire borrow base art until they have their own
        case Biome.grotto:
            if v == 5 {   // shallow tide pool
                p.px(0x16384a, 3, 6, 10, 5); p.px(0x16384a, 4, 5, 8, 1); p.px(0x16384a, 4, 11, 8, 1)
                p.px(0x2a6a8a, 4, 6, 8, 4); p.px(0x5ab0c8, 5, 6, 4, 1); p.px(0xc0f4ff, 6, 7, 2, 1, 0.8)
            } else {      // barnacle cluster in the corner
                p.px(pal.grout, 10, 11, 5, 4, 0.6)
                p.px(0xd8d0c0, 11, 12, 2, 2); p.px(0xd8d0c0, 13, 11, 2, 2); p.px(0x8a8478, 11, 13, 1, 1); p.px(0x8a8478, 14, 12, 1, 1)
            }
        case 1:
            if v == 5 {   // frost glint
                p.px(pal.speck, 10, 3, 1, 3, 0.9); p.px(pal.speck, 9, 4, 3, 1, 0.9)
                p.px(pal.speck, 4, 10, 1, 1, 0.7)
            } else {      // pale ice crack
                p.px(pal.floorHi, 3, 4, 3, 1); p.px(pal.floorHi, 6, 5, 1, 2); p.px(pal.floorHi, 7, 7, 3, 1); p.px(pal.floorHi, 10, 8, 1, 3)
                p.px(pal.grout, 3, 5, 3, 1, 0.5); p.px(pal.grout, 7, 8, 3, 1, 0.5)
            }
        case 2:
            if v == 5 {   // glowing lava seam
                p.px(0x1a0e0c, 2, 8, 12, 3)
                p.px(0xd8402a, 3, 9, 3, 1); p.px(0xd8402a, 6, 8, 1, 1); p.px(0xff8a2a, 6, 9, 4, 1); p.px(0xd8402a, 10, 10, 3, 1)
                p.px(0xffd23a, 7, 9, 2, 1)
            } else {      // ash smudge
                p.px(pal.floorHi, 5, 5, 4, 1, 0.5); p.px(pal.floorHi, 4, 6, 6, 2, 0.35); p.px(pal.grout, 5, 8, 5, 1, 0.35)
            }
        case 3:
            if v == 5 {   // faint rune diamond
                for i in 0..<3 {
                    p.px(pal.speck, 7 - i, 4 + i, 1, 1, 0.55); p.px(pal.speck, 8 + i, 4 + i, 1, 1, 0.55)
                    p.px(pal.speck, 7 - i, 11 - i, 1, 1, 0.55); p.px(pal.speck, 8 + i, 11 - i, 1, 1, 0.55)
                }
                p.px(pal.speck, 7, 7, 2, 2, 0.8); p.px(0xffffff, 7, 7, 1, 1, 0.5)
            } else {      // star specks
                p.px(pal.speck, 4, 4, 1, 1, 0.8); p.px(pal.speck, 11, 9, 1, 1, 0.8); p.px(0xffffff, 8, 12, 1, 1, 0.5)
            }
        default:
            if v == 5 {   // soft moss patch
                p.px(0x3a5a2a, 4, 7, 8, 4, 0.8); p.px(0x3a5a2a, 5, 6, 5, 1, 0.8); p.px(0x3a5a2a, 6, 11, 5, 1, 0.8)
                p.px(0x4f7a36, 5, 7, 6, 3); p.px(0x4f7a36, 6, 6, 3, 1)
                p.px(pal.accent, 6, 7, 3, 1); p.px(pal.accent, 5, 8, 1, 1)
            } else {      // moss filling the grout corner
                p.px(0x3a5a2a, 11, 15, 5, 1); p.px(0x3a5a2a, 15, 11, 1, 5)
                p.px(pal.accent, 12, 14, 3, 1); p.px(pal.accent, 14, 12, 1, 3); p.px(pal.accentHi, 13, 14, 1, 1)
            }
        }
    }

    // MARK: - Decor (sparse props baked on floors)

    private static func decorImages(_ pal: Palette, _ biome: Int) -> [(Pen) -> Void] {
        let bone: UInt32 = 0xe2d9bf, boneLo: UInt32 = 0xa89c80
        var list: [(Pen) -> Void] = [
            { p in   // pebbles
                p.px(pal.grout, 3, 10, 4, 3); p.px(pal.floorHi, 4, 10, 2, 1); p.px(pal.floorB, 4, 11, 2, 1)
                p.px(pal.grout, 9, 6, 3, 2); p.px(pal.floorHi, 9, 6, 2, 1)
                p.px(pal.grout, 11, 11, 2, 2); p.px(pal.floorHi, 11, 11, 1, 1)
            },
            { p in   // old bone
                p.px(0x000000, 3, 10, 11, 1, 0.25)
                p.px(boneLo, 3, 7, 2, 3); p.px(boneLo, 11, 7, 2, 3)
                p.px(bone, 4, 8, 8, 1); p.px(bone, 3, 7, 1, 1); p.px(bone, 11, 7, 1, 1)
                p.px(boneLo, 5, 9, 6, 1)
            },
        ]
        switch Biome.art(biome) {   // TEMP: the ruins and spire borrow base art until they have their own
        case Biome.grotto:
            list.append { p in   // spiral shell
                p.px(0x000000, 4, 12, 8, 1, 0.25)
                p.px(0xf0c8a0, 5, 7, 6, 5); p.px(0xffe8d0, 6, 7, 3, 1); p.px(0xc08868, 7, 9, 3, 1); p.px(0xc08868, 9, 8, 1, 3)
                p.px(0xffe8d0, 4, 10, 1, 2)
            }
            list.append { p in   // glowing kelp
                p.px(0x000000, 5, 13, 7, 1, 0.25)
                p.px(0x1f6a5a, 6, 5, 1, 8); p.px(0x2a8a6a, 7, 4, 1, 9); p.px(pal.accent, 9, 6, 1, 7); p.px(0x1f6a5a, 10, 8, 1, 5)
                p.px(pal.accentHi, 7, 4, 1, 1); p.px(pal.accentHi, 9, 6, 1, 1)
            }
        case 1:
            list.append { p in   // snow drift
                p.px(pal.grout, 3, 12, 10, 1, 0.5)
                p.px(0xe6f2fb, 4, 9, 8, 3); p.px(0xffffff, 6, 8, 4, 1); p.px(0xffffff, 5, 9, 3, 1); p.px(0xc4d8ea, 4, 11, 8, 1)
            }
            list.append { p in   // ice shard
                p.px(0x000000, 5, 12, 7, 1, 0.25)
                p.px(0x3a6a96, 7, 4, 3, 8); p.px(0x8fe8ff, 7, 5, 2, 6); p.px(0xffffff, 7, 5, 1, 3)
                p.px(0x3a6a96, 4, 8, 2, 4); p.px(0x8fe8ff, 4, 9, 1, 2)
            }
        case 2:
            list.append { p in   // cooling slag
                p.px(0x1a0e0c, 3, 7, 10, 5); p.px(0x2a1a16, 4, 7, 6, 1)
                p.px(0xd8402a, 5, 9, 3, 1); p.px(0xff8a2a, 8, 10, 3, 1); p.px(0xffd23a, 6, 9, 1, 1)
            }
            list.append { p in   // coal lumps
                p.px(0x000000, 4, 12, 9, 1, 0.3)
                p.px(0x161012, 4, 8, 5, 4); p.px(0x161012, 9, 9, 4, 3); p.px(0x3a2e30, 5, 8, 2, 1); p.px(0x3a2e30, 10, 9, 1, 1)
                p.px(0xff7a2a, 7, 11, 1, 1)
            }
        case 3:
            list.append { p in   // rift crystal
                p.px(0x000000, 5, 13, 8, 1, 0.3)
                p.px(0x2a1648, 7, 3, 4, 10); p.px(0xb07dff, 8, 4, 2, 8); p.px(0xf0e0ff, 8, 5, 1, 3)
                p.px(0x2a1648, 4, 8, 3, 5); p.px(0xb07dff, 5, 9, 1, 3)
            }
            list.append { p in   // floating mote ring
                p.px(pal.speck, 5, 5, 6, 1, 0.55); p.px(pal.speck, 5, 10, 6, 1, 0.55)
                p.px(pal.speck, 4, 6, 1, 4, 0.55); p.px(pal.speck, 11, 6, 1, 4, 0.55)
                p.px(0xffffff, 7, 7, 2, 2, 0.7)
            }
        default:
            list.append { p in   // grass tuft
                p.px(0x000000, 4, 13, 9, 1, 0.25)
                p.px(0x3f6a2c, 5, 9, 1, 4); p.px(pal.accentHi, 7, 7, 1, 6); p.px(pal.accent, 9, 9, 1, 4); p.px(pal.accent, 11, 10, 1, 3)
                p.px(pal.accent, 6, 11, 1, 2); p.px(0x3f6a2c, 8, 10, 1, 3)
            }
            list.append { p in   // tiny mushrooms
                p.px(0x000000, 4, 12, 9, 1, 0.25)
                p.px(0xe8dcc0, 6, 9, 1, 3); p.px(0x7a2a24, 4, 7, 5, 2); p.px(0xd0503a, 5, 7, 3, 1); p.px(0xffe0d0, 5, 7, 1, 1)
                p.px(0xe8dcc0, 11, 10, 1, 2); p.px(0x7a2a24, 10, 9, 3, 1); p.px(0xd0503a, 10, 9, 2, 1)
            }
        }
        return list
    }

    // MARK: - Wall pieces

    /// Brick face rows 0..23 (0 = just under the cap lip, 23 = meets the floor). Draws `rows` into the pen at `y0`.
    private static func drawFaceRows(_ p: Pen, _ pal: Palette, from f0: Int, to f1: Int, y0: Int, tx: Int, accent: Bool, biome: Int) {
        for f in f0...f1 {
            let y = y0 + (f - f0)
            switch f {
            case 0:
                p.px(pal.mortar, 0, y, 16, 1)
            case 22, 23:
                p.px(pal.faceBase, 0, y, 16, 1)
            default:
                let course = (f - 1) / 7, r = (f - 1) % 7
                if r == 6 { p.px(pal.mortar, 0, y, 16, 1); continue }
                // bricks 8px long, joints offset per course and per tile column
                let off = ((course % 2 == 0) ? 3 : 7) + (tx % 2 == 0 ? 0 : 4)
                let body = r == 0 ? pal.faceHi : (r >= 4 ? pal.faceLo : pal.face)
                p.px(body, 0, y, 16, 1)
                for j in [off % 8, off % 8 + 8] where j < 16 {
                    p.px(pal.mortar, j, y, 1, 1)
                    if r > 0 && j + 1 < 16 { p.px(pal.faceHi, j + 1, y, 1, 1, 0.35) }
                }
            }
        }
        guard accent else { return }
        // biome accent on a few face tiles (drawn over the lower face, rows 8..23 of the face)
        let a = f0 <= 8 && f1 >= 23
        guard a else { return }
        let base = y0 - f0
        switch Biome.art(biome) {   // TEMP: the ruins and spire borrow base art until they have their own
        case Biome.grotto:   // water seeping down the brick, glowing algae at its foot
            p.px(0x5ab0c8, 4, base + 8, 1, 9, 0.7); p.px(0xc0f4ff, 4, base + 9, 1, 2, 0.8)
            p.px(0x5ab0c8, 11, base + 10, 1, 6, 0.6)
            p.px(pal.accent, 2, base + 18, 5, 1); p.px(pal.accentHi, 3, base + 17, 2, 1); p.px(pal.accent, 10, base + 18, 4, 1)
        case 1:   // icicles hanging from a mortar line
            p.px(pal.accent, 3, base + 8, 3, 2); p.px(pal.accent, 4, base + 10, 1, 3); p.px(pal.accentHi, 3, base + 8, 1, 2)
            p.px(pal.accent, 10, base + 8, 2, 2); p.px(pal.accentHi, 11, base + 10, 1, 2)
        case 2:   // glowing crack
            p.px(0x1a0e0c, 5, base + 9, 2, 6); p.px(pal.accent, 5, base + 10, 1, 4); p.px(pal.accent, 6, base + 13, 2, 1)
            p.px(pal.accentHi, 5, base + 11, 1, 2)
        case 3:   // rune plate
            p.px(pal.mortar, 5, base + 9, 6, 7); p.px(pal.accent, 6, base + 10, 4, 1); p.px(pal.accent, 7, base + 11, 2, 3)
            p.px(pal.accentHi, 6, base + 14, 4, 1)
        default:  // moss drips from the cap
            p.px(pal.accent, 2, base + 8, 5, 1); p.px(pal.accent, 3, base + 9, 1, 3); p.px(pal.accent, 5, base + 9, 1, 2)
            p.px(pal.accentHi, 2, base + 8, 2, 1)
            p.px(pal.accent, 10, base + 8, 3, 1); p.px(pal.accent, 11, base + 9, 1, 4)
        }
    }

    // MARK: - Tile set (used for the menu backdrop and as reference images)

    static func tileImages(_ biome: Int) -> TileSet {
        if let t = tileCache[biome] { return t }
        let p = palette(biome)
        let floors = (0..<floorVariants).map { v in img { drawFloor($0, v, p, biome) } }
        let decor = decorImages(p, biome).map { d in img { d($0) } }
        let carpet = img { pen in drawRug(pen, p, lx: 1, ly: 1, w: 3, h: 3) }
        let faces = [false, true].map { acc in img { pen in drawFaceRows(pen, p, from: 8, to: 23, y0: 0, tx: 0, accent: acc, biome: biome) } }
        let top = img { pen in pen.px(p.top, 0, 0, 16, 16); pen.px(p.topHi, 0, 0, 16, 1) }
        let set = TileSet(floors: floors, decor: decor, carpet: carpet, faces: faces, top: top)
        tileCache[biome] = set
        return set
    }

    // MARK: - Rugs

    /// Rug tile at (lx, ly) inside a w x h rug (ly = 0 is the top row).
    private static func drawRug(_ p: Pen, _ pal: Palette, lx: Int, ly: Int, w: Int, h: Int) {
        p.px(pal.carpet, 0, 0, 16, 16)
        // quiet diamond lattice, period 8
        for y in 0..<16 {
            for x in 0..<16 {
                let gx = (lx * 16 + x) % 8, gy = (ly * 16 + y) % 8
                if gx == gy || gx == 7 - gy { p.px(pal.carpetHi, x, y) }
            }
        }
        let left = lx == 0, right = lx == w - 1, top = ly == 0, bottom = ly == h - 1
        // border band: outline, trim, dark gap
        if top { p.px(pal.carpetLo, 0, 0, 16, 5); p.px(pal.trim, 0, 1, 16, 2); p.px(lighten(pal.trim, 0.35), 0, 1, 16, 1) }
        if bottom { p.px(pal.carpetLo, 0, 11, 16, 5); p.px(pal.trim, 0, 13, 16, 2); p.px(0x000000, 0, 15, 16, 1, 0.35) }
        if left { p.px(pal.carpetLo, 0, 0, 5, 16); p.px(pal.trim, 1, 0, 2, 16); p.px(lighten(pal.trim, 0.35), 1, 0, 1, 16) }
        if right { p.px(pal.carpetLo, 11, 0, 5, 16); p.px(pal.trim, 13, 0, 2, 16); p.px(0x000000, 15, 0, 1, 16, 0.35) }
        // corner squares
        if (top || bottom) && (left || right) {
            let cx = left ? 1 : 12, cy = top ? 1 : 12
            p.px(pal.trim, cx, cy, 3, 3); p.px(pal.carpetLo, cx + 1, cy + 1, 1, 1)
        }
        if top { p.px(pal.carpetLo, 0, 0, 16, 1) }
        if left { p.px(pal.carpetLo, 0, 0, 1, 16) }
        // centre medallion
        if lx == w / 2 && ly == h / 2 {
            for i in 0..<5 {
                p.px(pal.carpetLo, 7 - i, 3 + i, 2 + i * 2, 1); p.px(pal.carpetLo, 7 - i, 12 - i, 2 + i * 2, 1)
            }
            for i in 0..<4 {
                p.px(pal.trim, 7 - i, 4 + i, 2 + i * 2, 1); p.px(pal.trim, 7 - i, 11 - i, 2 + i * 2, 1)
            }
            p.px(pal.carpet, 6, 7, 4, 2); p.px(lighten(pal.trim, 0.4), 7, 7, 2, 2)
        }
    }

    // MARK: - Build

    static func build(_ level: Level) -> SKNode {
        let node = SKNode()
        let biome = level.biome
        let pal = palette(biome)
        let decor = decorImages(pal, biome)
        let C = 32
        // rugs: inset by two tiles inside shops, treasure rooms and shrines
        var rugs: [Int: (x0: Int, y0: Int, w: Int, h: Int)] = [:]
        for r in level.rooms where r.type == .shop || r.type == .treasure || r.type == .shrine {
            rugs[r.id] = (r.x0 + 2, r.y0 + 2, r.w - 4, r.h - 4)
        }

        func t(_ x: Int, _ y: Int) -> Tile { level.tile(x, y) }
        func isWall(_ x: Int, _ y: Int) -> Bool { t(x, y) == .wall }
        func isOpen(_ x: Int, _ y: Int) -> Bool { let v = t(x, y); return v != .wall && v != .void }
        func isVoid(_ x: Int, _ y: Int) -> Bool { t(x, y) == .void }
        /// A wall seen from the front (floor directly below it).
        func isFace(_ x: Int, _ y: Int) -> Bool { isWall(x, y) && isOpen(x, y - 1) }
        /// The tile above a face shows the upper face rows and the cap (unless it is floor).
        func isFaceTop(_ x: Int, _ y: Int) -> Bool { !isOpen(x, y) && isFace(x, y - 1) }
        /// Void corner that continues a side wall's cap up to the top of a raised cap.
        func isCornerCap(_ x: Int, _ y: Int) -> Bool {
            isVoid(x, y) && isWall(x, y - 1) && !isFace(x, y - 1) && (isFaceTop(x - 1, y) || isFaceTop(x + 1, y))
        }
        /// Anything whose top surface is cap material at this tile (for edge continuity).
        func capLike(_ x: Int, _ y: Int) -> Bool { (isWall(x, y) && !isFace(x, y)) || isFaceTop(x, y) || isCornerCap(x, y) }

        /// Walls, raised caps over void, and the outer face under south walls.
        func drawWallish(_ p: Pen, _ x: Int, _ y: Int, _ h: UInt32) {
            let wall = isWall(x, y)
            if wall && isFace(x, y) {
                // lower 16 rows of the 24px face (rows 8..23); if floor is above, a short cap takes the top
                let accent = h % 9 == 0
                if isOpen(x, y + 1) {
                    capBlock(p, x, y, top: 0, height: 5, frontLip: true)
                    drawFaceRows(p, pal, from: 13, to: 23, y0: 5, tx: x, accent: false, biome: biome)
                } else {
                    drawFaceRows(p, pal, from: 8, to: 23, y0: 0, tx: x, accent: accent, biome: biome)
                }
                faceSides(p, x, y, from: 0, height: 16)
                return
            }
            if isFaceTop(x, y) {
                // upper 8 rows: cap; lower 8 rows: top of the face below
                capBlock(p, x, y, top: 0, height: 8, frontLip: true)
                drawFaceRows(p, pal, from: 0, to: 7, y0: 8, tx: x, accent: false, biome: biome)
                faceSides(p, x, y - 1, from: 8, height: 8)
                return
            }
            if wall || isCornerCap(x, y) {
                capBlock(p, x, y, top: 0, height: 16, frontLip: false)
                return
            }
            // void: outer face below a south wall
            if isWall(x, y + 1) {
                p.px(darken(pal.faceLo, 0.45), 0, 0, 16, 6)
                p.px(darken(pal.face, 0.35), 0, 0, 16, 1)
                p.px(darken(pal.mortar, 0.3), 0, 3, 16, 1)
                let off = x % 2 == 0 ? 5 : 13
                p.px(darken(pal.mortar, 0.3), off, 0, 1, 3)
                p.px(ink, 0, 6, 16, 1)
                p.px(0x000000, 0, 7, 16, 2, 0.35)
            }
        }

        /// Cap surface in rows top..<top+height of the tile at (x, y).
        func capBlock(_ p: Pen, _ x: Int, _ y: Int, top: Int, height: Int, frontLip: Bool) {
            p.px(pal.top, 0, top, 16, height)
            let bottomRow = top + height - 1
            // edges: lip toward floor, ink toward void, seamless toward other cap
            let upOpen = isOpen(x, y + 1)
            if !capLike(x, y + 1) {
                if upOpen { p.px(ink, 0, top, 16, 1); p.px(pal.rim, 0, top + 1, 16, 1) } else { p.px(ink, 0, top, 16, 1); p.px(pal.topHi, 0, top + 1, 16, 1) }
            }
            for (dx, xs) in [(-1, 0), (1, 15)] {
                let nx = x + dx
                if capLike(nx, y) {
                    // a full cap beside a raised cap: seam only where the neighbour turns into face
                    if height == 16 && isFaceTop(nx, y) { p.px(ink, xs, top + 8, 1, 8) }
                    continue
                }
                p.px(ink, xs, top, 1, height)
                p.px(isOpen(nx, y) ? pal.rim : pal.topHi, dx < 0 ? 1 : 14, top + 1, 1, max(0, height - 1))
            }
            if frontLip {
                p.px(pal.topHi, 0, bottomRow - 1, 16, 1)
                p.px(pal.rim, 0, bottomRow, 16, 1)
            } else if !capLike(x, y - 1) {
                if isOpen(x, y - 1) || isFace(x, y - 1) {
                    p.px(pal.topHi, 0, bottomRow - 1, 16, 1); p.px(pal.rim, 0, bottomRow, 16, 1)
                } else {
                    p.px(ink, 0, bottomRow, 16, 1)
                }
            }
        }

        /// Dark seams where a face meets the side of a cap column or open space.
        func faceSides(_ p: Pen, _ x: Int, _ fy: Int, from top: Int, height: Int) {
            for (dx, xs) in [(-1, 0), (1, 15)] {
                let nx = x + dx
                if isFace(nx, fy) { continue }
                if isWall(nx, fy) || isCornerCap(nx, fy + 1) || isWall(nx, fy + 1) {
                    p.px(0x000000, dx < 0 ? 0 : 14, top, 2, height, 0.28)   // recessed beside a cap column
                } else {
                    p.px(ink, xs, top, 1, height)
                }
            }
        }

        for cy in stride(from: 0, to: level.h, by: C) {
            for cx in stride(from: 0, to: level.w, by: C) {
                var any = false
                for y in max(0, cy - 1)..<min(cy + C + 1, level.h) where !any {
                    for x in cx..<min(cx + C, level.w) where t(x, y) != .void { any = true; break }
                }
                guard any else { continue }

                let fmt = UIGraphicsImageRendererFormat()
                fmt.scale = 1
                fmt.opaque = false
                let image = UIGraphicsImageRenderer(size: CGSize(width: C * 16, height: C * 16), format: fmt).image { ctx in
                    let c = ctx.cgContext
                    c.interpolationQuality = .none
                    for ly in 0..<C {
                        for lx in 0..<C {
                            let x = cx + lx, y = cy + ly
                            guard level.inBounds(x, y) else { continue }
                            let p = Pen(c: c, ox: lx * 16, oy: (C - 1 - ly) * 16)
                            let h = tileHash(x, y, biome)
                            let tile = t(x, y)

                            if tile == .void || tile == .wall {
                                drawWallish(p, x, y, h)
                                continue
                            }

                            // --- floor (doors and crates sit on floor) ---
                            let ri = Int(level.roomIndex[level.idx(x, y)])
                            var onRug = false
                            if ri >= 0, let rug = rugs[ri], x >= rug.x0, x < rug.x0 + rug.w, y >= rug.y0, y < rug.y0 + rug.h {
                                onRug = true
                                drawRug(p, pal, lx: x - rug.x0, ly: rug.y0 + rug.h - 1 - y, w: rug.w, h: rug.h)
                            }
                            if !onRug {
                                drawFloor(p, floorVariant(h), pal, biome)
                                if tile == .floor && ri >= 0 && (h / 100) % 100 < 4 {
                                    decor[Int((h / 10_000) % UInt32(decor.count))](p)
                                }
                            }
                            // crisp contact shadows (light from the top-left)
                            if isWall(x, y + 1) {
                                p.px(0x000000, 0, 0, 16, 3, 0.34)
                                p.px(0x000000, 0, 3, 16, 2, 0.16)
                            }
                            if isWall(x - 1, y) {
                                p.px(0x000000, 0, isWall(x, y + 1) ? 5 : 0, 3, isWall(x, y + 1) ? 11 : 16, 0.24)
                            } else if isWall(x - 1, y + 1) && !isWall(x, y + 1) {
                                p.px(0x000000, 0, 0, 3, 3, 0.2)
                            }
                            if isWall(x + 1, y) { p.px(0x000000, 15, 0, 1, 16, 0.14) }
                        }
                    }

                }
                let tex = SKTexture(image: image)
                tex.filteringMode = .nearest
                let s = SKSpriteNode(texture: tex)
                s.anchorPoint = .zero
                s.size = CGSize(width: CGFloat(C) * K.tile, height: CGFloat(C) * K.tile)
                s.position = CGPoint(x: CGFloat(cx) * K.tile, y: CGFloat(cy) * K.tile)
                s.zPosition = 0
                node.addChild(s)
            }
        }
        return node
    }

    /// Wall-face tiles along each room's top wall that get a torch.
    static func torchSpots(_ level: Level) -> [CGPoint] {
        var spots: [CGPoint] = []
        for r in level.rooms {
            let y = r.y0 + r.h
            var x = r.x0 + 2
            while x <= r.x0 + r.w - 3 {
                if level.tile(x, y) == .wall && level.tile(x, y - 1) == .floor {
                    spots.append(level.center(x, y))
                }
                x += 4
            }
        }
        return spots
    }
}
