import Foundation

/// Original enemy pixel art. Sprites are written as fill-only grids and wrapped in `ol(...)`,
/// which pads them by one pixel and adds the 'k' outline around the whole silhouette.
enum EnemyArt {
    static let ink: UInt32 = 0x0d0b14

    /// Pads by 1px and outlines the silhouette (4-neighbour) with 'k'.
    static func ol(_ rows: [String]) -> [String] {
        let w = (rows.map { $0.count }.max() ?? 0) + 2
        var g: [[Character]] = [Array(repeating: ".", count: w)]
        for r in rows { g.append(["."] + Array(r) + Array(repeating: ".", count: w - 1 - r.count)) }
        g.append(Array(repeating: ".", count: w))
        var out = g
        let h = g.count
        for y in 0..<h {
            for x in 0..<w where g[y][x] == "." {
                let n = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                if n.contains(where: { $0.0 >= 0 && $0.0 < w && $0.1 >= 0 && $0.1 < h && g[$0.1][$0.0] != "." }) {
                    out[y][x] = "k"
                }
            }
        }
        return out.map { String($0) }
    }
}
