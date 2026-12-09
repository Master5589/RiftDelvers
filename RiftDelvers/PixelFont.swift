import SpriteKit
import UIKit

/// Hand-made 5x7 bitmap font rendered with a dark outline, so all text matches the pixel art.
enum PixelFont {
    static let lineHeight = 9
    private static var cache: [String: SKTexture] = [:]

    private static let glyphs: [Character: [String]] = [
        "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
        "C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
        "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
        "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
        "F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
        "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
        "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
        "I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
        "J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
        "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
        "L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
        "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
        "N": ["#...#", "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
        "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
        "Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
        "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
        "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
        "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
        "U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
        "V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
        "W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
        "X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
        "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
        "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
        "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
        "1": [".#.", "##.", ".#.", ".#.", ".#.", ".#.", "###"],
        "2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
        "3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
        "4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
        "5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
        "6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
        "7": ["#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.."],
        "8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
        "9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
        " ": ["...", "...", "...", "...", "...", "...", "..."],
        ".": [".", ".", ".", ".", ".", ".", "#"],
        ",": ["..", "..", "..", "..", "..", ".#", "#."],
        ":": [".", ".", "#", ".", ".", "#", "."],
        ";": ["..", "..", ".#", "..", "..", ".#", "#."],
        "!": ["#", "#", "#", "#", "#", ".", "#"],
        "?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
        "'": ["#", "#", ".", ".", ".", ".", "."],
        "\"": ["#.#", "#.#", "...", "...", "...", "...", "..."],
        "-": ["....", "....", "....", "####", "....", "....", "...."],
        "+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
        "/": ["....#", "...#.", "...#.", "..#..", ".#...", ".#...", "#...."],
        "(": [".#", "#.", "#.", "#.", "#.", "#.", ".#"],
        ")": ["#.", ".#", ".#", ".#", ".#", ".#", "#."],
        "[": ["##", "#.", "#.", "#.", "#.", "#.", "##"],
        "]": ["##", ".#", ".#", ".#", ".#", ".#", "##"],
        "%": ["##..#", "##.#.", "...#.", "..#..", ".#...", ".#.##", "#..##"],
        "=": ["....", "....", "####", "....", "####", "....", "...."],
        "·": [".", ".", ".", "#", ".", ".", "."],
        "*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
        "&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
        "<": ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"],
        ">": ["#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..."],
        "_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
    ]

    private static func glyph(_ c: Character) -> [String] {
        let mapped: Character
        switch c {
        case "—", "–": mapped = "-"
        case "’", "‘": mapped = "'"
        case "“", "”": mapped = "\""
        default: mapped = String(c).uppercased().first ?? c
        }
        return glyphs[mapped] ?? glyphs["?"]!
    }

    static func width(_ s: String) -> Int {
        guard !s.isEmpty else { return 0 }
        return s.reduce(0) { $0 + glyph($1)[0].count } + s.count - 1
    }

    static func lines(_ text: String, maxWidth: Int?) -> [String] {
        var out: [String] = []
        for para in text.components(separatedBy: "\n") {
            guard let mw = maxWidth else { out.append(para); continue }
            var line = ""
            for word in para.split(separator: " ", omittingEmptySubsequences: false).map(String.init) {
                let candidate = line.isEmpty ? word : line + " " + word
                if width(candidate) <= mw || line.isEmpty {
                    line = candidate
                } else {
                    out.append(line)
                    line = word
                }
            }
            out.append(line)
        }
        return out
    }

    static func texture(_ text: String, color: UIColor, wrap: Int?, align: SKLabelHorizontalAlignmentMode) -> SKTexture {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        let key = "\(text)|\(Int(r * 255)),\(Int(g * 255)),\(Int(b * 255)),\(Int(a * 255))|\(wrap ?? -1)|\(align.rawValue)"
        if let t = cache[key] { return t }
        if cache.count > 900 { cache.removeAll() }

        let ls = lines(text, maxWidth: wrap)
        let maxW = max(1, ls.map(width).max() ?? 1)
        let w = maxW + 2
        let h = ls.count * lineHeight - 2 + 2
        var mask = Array(repeating: Array(repeating: UInt8(0), count: w), count: h)  // 0 empty, 1 glyph, 2 glyph-shade
        for (li, line) in ls.enumerated() {
            let lw = width(line)
            var x = 1 + (align == .left ? 0 : (align == .right ? maxW - lw : (maxW - lw) / 2))
            let y0 = 1 + li * lineHeight
            for ch in line {
                let gl = glyph(ch)
                for (gy, row) in gl.enumerated() {
                    for (gx, px) in row.enumerated() where px == "#" {
                        mask[y0 + gy][x + gx] = gy >= 5 ? 2 : 1
                    }
                }
                x += gl[0].count + 1
            }
        }
        let shade = UIColor(red: r * 0.72, green: g * 0.72, blue: b * 0.72, alpha: a)
        let tex = PixelArt.custom("font:" + key, size: CGSize(width: w, height: h)) { c in
            c.setFillColor(UIColor(hex: 0x0d0b14, alpha: a).cgColor)
            for y in 0..<h {
                for x in 0..<w where mask[y][x] == 0 {
                    var near = false
                    for oy in -1...1 where !near {
                        for ox in -1...1 {
                            let nx = x + ox, ny = y + oy
                            if nx >= 0, ny >= 0, nx < w, ny < h, mask[ny][nx] != 0 { near = true; break }
                        }
                    }
                    if near { c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
            for y in 0..<h {
                for x in 0..<w where mask[y][x] != 0 {
                    c.setFillColor((mask[y][x] == 2 ? shade : color).cgColor)
                    c.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
        cache[key] = tex
        return tex
    }
}
