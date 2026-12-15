import SpriteKit
import UIKit

/// Renders text-based pixel art into nearest-filtered textures (cached).
enum PixelArt {
    private static var cache: [String: SKTexture] = [:]

    static func pal(_ map: [Character: UInt32]) -> [Character: UIColor] { map.mapValues { UIColor(hex: $0) } }

    /// `rim`: lighter colours for pixels on the sprite's top-left edge (see `texture(rim:)`).
    static func image(_ rows: [String], _ palette: [Character: UIColor], white: Bool = false,
                      rim: [Character: UIColor]? = nil) -> UIImage {
        let h = rows.count
        let w = rows.map { $0.count }.max() ?? 1
        let grid = rows.map(Array.init)
        func open(_ x: Int, _ y: Int) -> Bool {
            guard y >= 0, x >= 0, y < grid.count, x < grid[y].count else { return true }
            return grid[y][x] == "." || grid[y][x] == "k"
        }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: fmt).image { ctx in
            let c = ctx.cgContext
            for (y, row) in grid.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard ch != ".", var col = palette[ch] else { continue }
                    if let rim, ch != "k", open(x, y - 1) || open(x - 1, y), let lit = rim[ch] { col = lit }
                    c.setFillColor(white ? UIColor.white.cgColor : col.cgColor)
                    c.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
    }

    /// `rim`: characters (heroes, foes, bosses) get a one-pixel rim of light along their top-left edge,
    /// the way the art is already lit, so they separate from the floor even where the colours are close.
    static func texture(_ key: String, _ rows: [String], _ palette: [Character: UInt32], white: Bool = false,
                        rim: Bool = false) -> SKTexture {
        let k = (white ? key + "#w" : key) + (rim && !white ? "#r" : "")
        if let t = cache[k] { return t }
        let rimPal = rim && !white ? pal(palette.mapValues { lighten($0, 0.45) }) : nil
        let t = SKTexture(image: image(rows, pal(palette), white: white, rim: rimPal))
        t.filteringMode = .nearest
        cache[k] = t
        return t
    }

    static func custom(_ key: String, size: CGSize, draw: (CGContext) -> Void) -> SKTexture {
        if let t = cache[key] { return t }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { draw($0.cgContext) }
        let t = SKTexture(image: img)
        t.filteringMode = .nearest
        cache[key] = t
        return t
    }

    /// Pixelated round bullet with a bright core and optional dark outline.
    static func bullet(radius r: Int, color: UInt32, outline: UInt32? = nil) -> SKTexture {
        let o = outline == nil ? 0 : 1
        let d = (r + o) * 2 + 1
        return custom("b\(r)_\(color)_\(outline ?? 0)", size: CGSize(width: d, height: d)) { c in
            let center = Double(r + o)
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x) - center, dy = Double(y) - center
                    let dd = dx * dx + dy * dy
                    var col: UIColor?
                    if dd <= Double(r * r) * 0.22 { col = .white }
                    else if dd <= Double(r * r) + 0.5 { col = UIColor(hex: color) }
                    else if let ol = outline, dd <= Double((r + 1) * (r + 1)) + 0.5 { col = UIColor(hex: ol) }
                    if let col { c.setFillColor(col.cgColor); c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    static func ring(radius r: Int, thickness t: Int, color: UInt32, alpha: CGFloat = 1) -> SKTexture {
        let d = r * 2 + 1
        return custom("ring\(r)_\(t)_\(color)_\(alpha)", size: CGSize(width: d, height: d)) { c in
            c.setFillColor(UIColor(hex: color, alpha: alpha).cgColor)
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dd = (dx * dx + dy * dy).squareRoot()
                    if dd <= Double(r) + 0.3 && dd >= Double(r - t) - 0.3 { c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    static func disc(radius r: Int, color: UInt32, alpha: CGFloat = 1) -> SKTexture {
        let d = r * 2 + 1
        return custom("disc\(r)_\(color)_\(alpha)", size: CGSize(width: d, height: d)) { c in
            c.setFillColor(UIColor(hex: color, alpha: alpha).cgColor)
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    if dx * dx + dy * dy <= Double(r * r) + 0.5 { c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    /// Crisp pixel ellipse used as a contact shadow under characters and props.
    static var shadow: SKTexture {
        if let t = cache["shadow"] { return t }
        let t = SKTexture(image: image(Sprites.shadowBlob, ["a": UIColor(white: 0, alpha: 0.32)]))
        t.filteringMode = .nearest
        cache["shadow"] = t
        return t
    }

    static var door: SKTexture {
        texture("door", Sprites.doorBars, ["k": 0x15111c, "m": 0x7d7a8c, "h": 0xb9b6c8, "R": 0xd0463c, "r": 0x8a2a26, "d": 0x4a4658])
    }

    /// Crescent slash effect pointing along +x.
    static func slash(color: UInt32) -> SKTexture {
        custom("slash\(color)", size: CGSize(width: 40, height: 40)) { c in
            c.setStrokeColor(UIColor(hex: color, alpha: 0.95).cgColor)
            c.setLineWidth(5)
            c.addArc(center: CGPoint(x: 6, y: 20), radius: 30, startAngle: -1.0, endAngle: 1.0, clockwise: false)
            c.strokePath()
            c.setStrokeColor(UIColor(white: 1, alpha: 0.9).cgColor)
            c.setLineWidth(2)
            c.addArc(center: CGPoint(x: 6, y: 20), radius: 31, startAngle: -0.75, endAngle: 0.75, clockwise: false)
            c.strokePath()
        }
    }

    static func floorBackdrop(biome: Int, cols: Int, rows: Int) -> SKTexture {
        let tiles = LevelRenderer.tileImages(biome)
        return custom("backdrop2_\(biome)_\(cols)_\(rows)", size: CGSize(width: cols * 16, height: rows * 16)) { c in
            c.interpolationQuality = .none
            for y in 0..<rows {
                for x in 0..<cols {
                    let img = tiles.floors[min(tiles.floors.count - 1, LevelRenderer.floorVariant(tileHash(x, y, biome)))]
                    img.draw(in: CGRect(x: x * 16, y: y * 16, width: 16, height: 16))
                }
            }
        }
    }
}

/// Convenience to build a sprite sized in world pixels.
func pixelSprite(_ tex: SKTexture, scale: CGFloat = 1) -> SKSpriteNode {
    let s = SKSpriteNode(texture: tex)
    let p = Layout.pixel(K.px * scale)   // whole device pixels per art pixel keeps the art uniform
    s.size = CGSize(width: tex.size().width * p, height: tex.size().height * p)
    return s
}

// MARK: - Sprite templates (all original designs)

enum Sprites {
    // Items & props: 'k' outline, light from the top-left, 3-4 tone ramps
    /// k / a / h only (other files recolor it)
    static let coin: [String] = [
        "..kkk..",
        ".khhak.",
        "khaaaak",
        "khaaaak",
        "kaaaaak",
        ".kaaak.",
        "..kkk..",
    ]
    /// same silhouette as `coin` with a shade tone 'd'
    static let coinShaded: [String] = [
        "..kkk..",
        ".khhak.",
        "khaaadk",
        "khadadk",
        "kaadadk",
        ".kaddk.",
        "..kkk..",
    ]
    static let orb: [String] = [
        ".kkk.",
        "khhak",
        "khaak",
        "kaadk",
        ".kkk.",
    ]
    static let potion: [String] = [
        "...kkk...",
        "...kck...",
        "..kkCkk..",
        "...kgk...",
        "..kgggk..",
        ".kgRRRdk.",
        "kgRhRRRdk",
        "kgRRRRRdk",
        "kgRRRRddk",
        ".kdRRddk.",
        "..kkkkk..",
    ]
    static let chest: [String] = [
        ".kkkkkkkkkkkkkk.",
        "kaLLLLLLLLLLLLak",
        "kaBBBBBBBBBBBBak",
        "kabBBBBBBBBBBbak",
        "kkkkkkkhhkkkkkkk",
        "kaBBBBkhakBBBBak",
        "kaBBBBkamkBBBBak",
        "kabBBBBkkBBBBbak",
        "kabBBBBBBBBBBbak",
        "kabbbbbbbbbbbbak",
        "kmmmmmmmmmmmmmmk",
        ".kkkkkkkkkkkkkk.",
    ]
    static let chestOpen: [String] = [
        ".kkkkkkkkkkkkkk.",
        "kaLLLLLLLLLLLLak",
        "kmbbbbbbbbbbbbmk",
        "kkkkkkkkkkkkkkkk",
        "kpppphhhhhhppppk",
        "kahpphhhhhhpphak",
        "kaBBBBBBBBBBBBak",
        "kabBBBBkkBBBBbak",
        "kabBBBBBBBBBBbak",
        "kabbbbbbbbbbbbak",
        "kmmmmmmmmmmmmmmk",
        ".kkkkkkkkkkkkkk.",
    ]
    static let crate: [String] = [
        "kkkkkkkkkkkkkkkk",
        "kLLLLLLLLLLLLLLk",
        "kLBBBBBBBBBBBBdk",
        "kLBkkkkkkkkkkBdk",
        "kLBkLBBBBBBbkBdk",
        "kLBkBLBBBBbbkBdk",
        "kLBkBBLBBbbBkBdk",
        "kLBkBBBLbbBBkBdk",
        "kLBkBBBbLBBBkBdk",
        "kLBkBBbbBLBBkBdk",
        "kLBkBbbBBBLBkBdk",
        "kLBkbbBBBBBLkBdk",
        "kLBkkkkkkkkkkBdk",
        "kLBBBBBBBBBBBBdk",
        "kddddddddddddddk",
        "kkkkkkkkkkkkkkkk",
    ]
    /// k / S / s / a only (recolored by the shrine)
    static let altar: [String] = [
        "kkkkkkkkkkkkkkkk",
        "kSSSSSSSSSSSSSsk",
        "kssssssssssssssk",
        ".kkkkkkkkkkkkkk.",
        ".kSSSSSaSSSSSsk.",
        ".kSSSSaSaSSSSsk.",
        ".kSSSaSSSaSSSsk.",
        ".kSSSSaSaSSSSsk.",
        ".kSSSSSaSSSSSsk.",
        ".kssssssssssssk.",
        "kkkkkkkkkkkkkkkk",
        "kSSSSSSSSSSSSSsk",
        "kkkkkkkkkkkkkkkk",
    ]
    /// k / a / h only (recolored by other files)
    static let gem: [String] = [
        "..kkkkk..",
        ".khhhaak.",
        "khhaaaaak",
        "kaaaaaaak",
        ".kaaaaak.",
        "..kaaak..",
        "...kak...",
        "....k....",
    ]
    /// same silhouette as `gem` with a shade tone 'd'
    static let gemShaded: [String] = [
        "..kkkkk..",
        ".khhhaak.",
        "khhaaaadk",
        "kaaaaaddk",
        ".kaaaddk.",
        "..kaadk..",
        "...kdk...",
        "....k....",
    ]
    static let pedestal: [String] = [
        "kkkkkkkkkkkk",
        "khhhhhhhhhhk",
        "kSSSSSSSSSsk",
        "kkkkkkkkkkkk",
        "..khSSSSsk..",
        "..khSsSSsk..",
        "..khSsSSsk..",
        "..khSSSSsk..",
        ".kkkkkkkkkk.",
        ".khSSSSSSsk.",
        ".kkkkkkkkkk.",
    ]
    static let heart: [String] = [
        ".kkk.kkk.",
        "khhRkRRRk",
        "khRRRRRdk",
        "kRRRRRRdk",
        ".kRRRRdk.",
        "..kRRdk..",
        "...kdk...",
        "....k....",
    ]
    /// k / M / h only
    static let shield: [String] = [
        "kkkkkkkk",
        "khhhMMMk",
        "khMMMMMk",
        "khMMMMMk",
        "kMMMMMMk",
        ".kMMMMk.",
        "..kMMk..",
        "...kk...",
    ]
    static let shieldShaded: [String] = [
        "kkkkkkkk",
        "khhhMMMk",
        "khMMMMdk",
        "khMMMMdk",
        "kMMMMMdk",
        ".kMMMdk.",
        "..kMdk..",
        "...kk...",
    ]
    /// k / a only
    static let bolt: [String] = [
        "....kkk",
        "...kaak",
        "..kaak.",
        ".kaakkk",
        "kaaaaak",
        "kkkaak.",
        "..kak..",
        ".kak...",
        ".kk....",
    ]
    static let boltShaded: [String] = [
        "....kkk",
        "...khak",
        "..khak.",
        ".khakkk",
        "khaaaak",
        "kkkhak.",
        "..kak..",
        ".kak...",
        ".kk....",
    ]
    static let pointer: [String] = [
        "...kk....",
        "..khHk...",
        "..khHk...",
        "..khHkkk.",
        "kkkhHHHHk",
        "khkhHHHHk",
        "khHHHHHdk",
        ".kHHHHHdk",
        "..kdddkk.",
        "...kkkk..",
    ]
    static let flame: [String] = [
        "...k....",
        "..kak...",
        "..kaak..",
        ".kaahak.",
        ".kahhak.",
        "kaahhhak",
        "kahhhhak",
        "kaahhaak",
        ".kaaaak.",
        "..kkkk..",
    ]
    static let hourglass: [String] = [
        "kkkkkkkk",
        "kaaaaaak",
        ".kaaaak.",
        "..kaak..",
        "...kk...",
        "...kk...",
        "..k..k..",
        ".k.aa.k.",
        "kaaaaaak",
        "kkkkkkkk",
    ]
    static let turret: [String] = [
        "...kkkk...",
        "..kMMMMkkk",
        "..kMaMMMMk",
        "..kMMMMkkk",
        "...kkkk...",
        "....kk....",
        "...kMMk...",
        "..kMMMMk..",
        ".kkkkkkkk.",
    ]
    static let doorBars: [String] = [
        "kkkkkkkkkkkkkkkk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kkkkkkkkkkkkkkkk",
        "kRRRRRRRRRRRRRRk",
        "krrrrrrrrrrrrrrk",
        "kkkkkkkkkkkkkkkk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kmhmkmhmkmhmkmhk",
        "kddddddddddddddk",
        "kkkkkkkkkkkkkkkk",
    ]
    static let shadowBlob: [String] = [
        "...aaaaaaaa...",
        ".aaaaaaaaaaaa.",
        "aaaaaaaaaaaaaa",
        "aaaaaaaaaaaaaa",
        ".aaaaaaaaaaaa.",
        "...aaaaaaaa...",
    ]
}

// MARK: - Common textures

enum Tex {
    static let ink: UInt32 = 0x0d0b14
    static var coin: SKTexture { PixelArt.texture("coin", Sprites.coinShaded, ["k": ink, "a": 0xf5c542, "h": 0xfff2a8, "d": 0xc08a28]) }
    static var orb: SKTexture { PixelArt.texture("orb", Sprites.orb, ["k": 0x123a7a, "a": 0x4fa8ff, "h": 0xe6f6ff, "d": 0x2a6ad8]) }
    static var potion: SKTexture {
        PixelArt.texture("potion", Sprites.potion, ["k": ink, "c": 0xd9c9a3, "C": 0x9c8a66, "g": 0xc8d4e8, "R": 0xe0384a, "h": 0xffb3bd, "d": 0x9a1e34])
    }
    static var energyPotion: SKTexture {
        PixelArt.texture("epotion", Sprites.potion, ["k": ink, "c": 0xd9c9a3, "C": 0x9c8a66, "g": 0xc8d4e8, "R": 0x3a8cff, "h": 0xb8dcff, "d": 0x1f4fae])
    }
    static var crate: SKTexture { PixelArt.texture("crate", Sprites.crate, ["k": 0x1e130c, "L": 0xc89058, "B": 0xa0683a, "b": 0x7c4e2a, "d": 0x5e3a1e]) }
    static var heart: SKTexture { PixelArt.texture("heart", Sprites.heart, ["k": ink, "R": 0xe0384a, "h": 0xffb3bd, "d": 0xa01e36]) }
    static var shield: SKTexture { PixelArt.texture("shieldi", Sprites.shieldShaded, ["k": ink, "M": 0xa9b0c0, "h": 0xffffff, "d": 0x6e7488]) }
    static var bolt: SKTexture { PixelArt.texture("bolt", Sprites.boltShaded, ["k": ink, "a": 0x4fa8ff, "h": 0xd8f0ff]) }
    static var gem: SKTexture { PixelArt.texture("gem", Sprites.gemShaded, ["k": 0x10202a, "a": 0x3ee0d0, "h": 0xe0fffb, "d": 0x1f9a96]) }
    static var hand: SKTexture { PixelArt.texture("hand", Sprites.pointer, ["k": ink, "H": 0xffe2c0, "h": 0xffffff, "d": 0xd8a878]) }
    static var pedestal: SKTexture { PixelArt.texture("pedestal", Sprites.pedestal, ["k": ink, "h": 0xa8a4bc, "S": 0x7c7890, "s": 0x5a566c]) }

    /// Gem in any colour, with derived highlight and shade (blessings, UI).
    static func gem(_ color: UInt32) -> SKTexture {
        PixelArt.texture("gemc\(color)", Sprites.gemShaded, ["k": ink, "a": color, "h": lighten(color, 0.7), "d": darken(color, 0.35)])
    }

    static func chest(_ kind: Int, open: Bool) -> SKTexture {
        // 0 = weapon chest (blue/gold), 1 = reward chest (wood/iron), 2 = boss chest (purple/gold)
        let pals: [[Character: UInt32]] = [
            ["k": 0x15111c, "B": 0x3a5fb0, "b": 0x27427f, "L": 0x5a80d0, "a": 0xf2c94c, "m": 0xb08a2a, "p": 0x0a0810, "h": 0xfff2a8],
            ["k": 0x1e130c, "B": 0xa0683a, "b": 0x6e4426, "L": 0xc08a52, "a": 0xbfbfbf, "m": 0x7a7a86, "p": 0x0a0810, "h": 0xf5c542],
            ["k": 0x15111c, "B": 0x7a3ab0, "b": 0x52277f, "L": 0x9a5ad0, "a": 0xf2c94c, "m": 0xb08a2a, "p": 0x0a0810, "h": 0xffffff],
        ]
        return PixelArt.texture("chest\(kind)\(open)", open ? Sprites.chestOpen : Sprites.chest, pals[min(max(kind, 0), 2)])
    }
}

// MARK: - UI, lighting and prop textures

extension PixelArt {
    /// 12x12 art-pixel frame (each art pixel = 2x2 texels), used as a 9-slice.
    private static func frame(_ key: String, _ rows: [String], _ pal: [Character: UInt32]) -> SKTexture {
        custom(key, size: CGSize(width: 24, height: 24)) { c in
            for (y, row) in rows.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let col = pal[ch] else { continue }
                    c.setFillColor(UIColor(hex: col).cgColor)
                    c.fill(CGRect(x: x * 2, y: y * 2, width: 2, height: 2))
                }
            }
        }
    }

    /// Window frame: ink outline, coloured border, lit top row, shaded bottom row.
    static func panel(fill: UInt32, border: UInt32) -> SKTexture {
        let rows = [
            "..kkkkkkkk..",
            ".kBBBBBBBBk.",
            "kBHHHHHHHHBk",
            "kBFFFFFFFFBk",
            "kBFFFFFFFFBk",
            "kBFFFFFFFFBk",
            "kBFFFFFFFFBk",
            "kBFFFFFFFFBk",
            "kBFFFFFFFFBk",
            "kBSSSSSSSSBk",
            ".kBBBBBBBBk.",
            "..kkkkkkkk..",
        ]
        return frame("panel\(fill)_\(border)", rows,
                     ["k": 0x0d0b14, "B": border, "F": fill, "H": lighten(fill, 0.1), "S": darken(fill, 0.22)])
    }

    /// Raised button: lit top bevel and left edge, darker right edge and a 2px bottom lip.
    static func buttonFrame(fill: UInt32) -> SKTexture {
        let rows = [
            "..kkkkkkkk..",
            ".kTTTTTTTTk.",
            "kTTFFFFFFFEk",
            "kTFFFFFFFFEk",
            "kTFFFFFFFFEk",
            "kTFFFFFFFFEk",
            "kTFFFFFFFFEk",
            "kTFFFFFFFFEk",
            "kEFFFFFFFFEk",
            "kDDDDDDDDDDk",
            ".kDDDDDDDDk.",
            "..kkkkkkkk..",
        ]
        return frame("btn\(fill)", rows,
                     ["k": 0x0d0b14, "T": lighten(fill, 0.3), "F": fill, "E": darken(fill, 0.14), "D": darken(fill, 0.42)])
    }

    /// Recessed well: dark top-left inner edge, faint lit bottom edge.
    static func insetFrame(fill: UInt32) -> SKTexture {
        let rows = [
            "..kkkkkkkk..",
            ".kDDDDDDDDk.",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kDFFFFFFFFFk",
            "kFFFFFFFFFLk",
            ".kLLLLLLLLk.",
            "..kkkkkkkk..",
        ]
        return frame("inset\(fill)", rows,
                     ["k": 0x0d0b14, "D": darken(fill, 0.4), "F": fill, "L": lighten(fill, 0.12)])
    }

    /// Round pixel button with outline, rim, top-left highlight and bottom-right shade.
    static func roundButton(radius r: Int, color: UInt32) -> SKTexture {
        let d = r * 2 + 1
        return custom("rbtn\(r)_\(color)", size: CGSize(width: d, height: d)) { c in
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    var col: UInt32?
                    if dist <= Double(r) + 0.3 {
                        if dist > Double(r) - 1 { col = 0x0d0b14 }
                        else if dist > Double(r) - 2.2 { col = lighten(color, 0.35) }
                        else if dx + dy < -Double(r) * 0.9 && dist > Double(r) * 0.55 { col = lighten(color, 0.18) }
                        else if dx + dy > Double(r) * 0.9 && dist > Double(r) * 0.55 { col = darken(color, 0.25) }
                        else { col = color }
                    }
                    if let col { c.setFillColor(UIColor(hex: col).cgColor); c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    /// Smooth radial glow (white), tinted via colorBlendFactor and drawn additively.
    static var softGlow: SKTexture {
        if let t = glowCache { return t }
        let size = CGSize(width: 64, height: 64)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            let colors = [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 1, alpha: 0.35).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.35, 1])!
            ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 32, y: 32), startRadius: 0,
                                             endCenter: CGPoint(x: 32, y: 32), endRadius: 32, options: [])
        }
        let t = SKTexture(image: img)
        glowCache = t
        return t
    }
    nonisolated(unsafe) private static var glowCache: SKTexture?

    /// The darkening layer over the floor (GameScene.shade): full light in the middle falling to 74% at
    /// the edge. Drawn with `.multiply`, so it only ever darkens. Smooth (linear) on purpose: it's light.
    static var lightPool: SKTexture {
        if let t = lightPoolCache { return t }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        let img = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128), format: fmt).image { ctx in
            ctx.cgContext.setFillColor(UIColor(white: 0.74, alpha: 1).cgColor)
            ctx.cgContext.fill(CGRect(x: 0, y: 0, width: 128, height: 128))
            let colors = [UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 1, alpha: 1).cgColor, UIColor(white: 0.74, alpha: 1).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.25, 1])!
            ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0,
                                             endCenter: CGPoint(x: 64, y: 64), endRadius: 64, options: [])
        }
        let t = SKTexture(image: img)
        t.filteringMode = .linear
        lightPoolCache = t
        return t
    }
    nonisolated(unsafe) private static var lightPoolCache: SKTexture?

    static var vignette: SKTexture {
        let size = CGSize(width: 128, height: 128)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            // soft falloff: clear centre, gentle darkening only toward the corners
            let colors = [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 0).cgColor,
                          UIColor(white: 0, alpha: 0.14).cgColor, UIColor(white: 0, alpha: 0.42).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.45, 0.75, 1])!
            ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0,
                                             endCenter: CGPoint(x: 64, y: 64), endRadius: 92, options: [.drawsAfterEndLocation])
        }
        return SKTexture(image: img)
    }

    static func star(_ color: UInt32) -> SKTexture {
        texture("star\(color)", ["...h...", "...h...", "..hAh..", "hhAAAhh", "..hAh..", "...h...", "...h..."], ["h": color, "A": 0xffffff])
    }

    static func flame(_ biome: Int, frame: Int) -> SKTexture {
        let pals: [[Character: UInt32]] = [
            ["a": 0xe0602a, "A": 0xffb03a, "h": 0xfff2a8, "k": 0x2a1a10],
            ["a": 0x3a8cff, "A": 0x8fe8ff, "h": 0xffffff, "k": 0x10202a],
            ["a": 0xd8302a, "A": 0xff8a2a, "h": 0xffe066, "k": 0x2a0a06],
            ["a": 0x8a3aff, "A": 0xd08aff, "h": 0xffffff, "k": 0x140a24],
            ["a": 0x1f9a8a, "A": 0x5affd8, "h": 0xe0fff8, "k": 0x0a2422],   // grotto: glowing algae lamps
        ]
        let rows = frame == 0
            ? ["..a..", "..a..", ".aAa.", ".aAa.", "aAhAa", "aAhAa", ".ahA."]
            : ["...a.", "..a..", ".aAa.", "aAAa.", "aAhAa", "aAhAa", ".Aha."]
        return texture("flame2_\(biome)_\(frame)", rows, pals[Biome.art(biome) == Biome.grotto ? 4 : min(Biome.base(biome), 3)])
    }

    static var bracket: SKTexture {
        texture("bracket2", ["kkkkkkk", "kMhhhMk", ".kMMMk.", "..kMk..", "..kMk..", "...k..."],
                ["k": 0x0d0b14, "M": 0x5a5468, "h": 0x8e88a0])
    }
}
