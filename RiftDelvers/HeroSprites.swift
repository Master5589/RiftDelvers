import Foundation

// MARK: - Hero rig (all original designs)

/// Animation poses every hero provides.
enum HeroPose: Int, CaseIterable {
    case idle0, idle1, walk0, walk1, walk2, walk3, fallen

    static let idle: [HeroPose] = [.idle0, .idle1]
    static let walk: [HeroPose] = [.walk0, .walk1, .walk2, .walk3]

    /// Which leg variant the pose uses (stand, contact A, pass A, contact B, pass B).
    var legs: Int { [0, 0, 1, 2, 3, 4, 0][rawValue] }
    /// How many pixels the upper body sinks (breathing / foot contact).
    var sink: Int { [0, 1, 1, 0, 1, 0, 0][rawValue] }
}

/// A 16x18 chibi hero made of two layers: `upper` (head + torso, rows 0-14) and `legs`
/// (rows 15-17, five variants). The upper layer sinks 1px on breathing and foot-contact
/// frames, so the feet stay planted while the body bobs. The outline is closed automatically.
struct HeroRig {
    static let width = 16
    static let height = 18

    let upper: [String]
    /// stand, contact A, pass A, contact B, pass B
    let legs: [[String]]
    /// Pixel swaps applied to the fallen pose (closed eyes).
    var closedEyes: [Character: Character] = [:]

    func rows(_ pose: HeroPose) -> [String] {
        if pose == .fallen { return fallenRows() }
        var grid = Array(repeating: Array(repeating: Character("."), count: Self.width), count: Self.height)
        func stamp(_ rows: [String], _ y0: Int) {
            for (j, row) in rows.enumerated() where y0 + j < Self.height {
                for (i, ch) in row.enumerated() where ch != "." && i < Self.width { grid[y0 + j][i] = ch }
            }
        }
        stamp(legs[pose.legs], upper.count)
        stamp(upper, pose.sink)
        return Self.outlined(grid).map { String($0) }
    }

    /// Closes the silhouette: every empty pixel touching a coloured pixel (4-neighbour)
    /// becomes outline, so leg gaps and bobbing frames never leave an edge unlined.
    static func outlined(_ g: [[Character]]) -> [[Character]] {
        var out = g
        let h = g.count, w = g[0].count
        for y in 0..<h {
            for x in 0..<w where g[y][x] == "." {
                for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    let xx = x + dx, yy = y + dy
                    guard xx >= 0, xx < w, yy >= 0, yy < h else { continue }
                    let c = g[yy][xx]
                    if c != "." && c != "k" { out[y][x] = "k"; break }
                }
            }
        }
        return out
    }

    /// The standing pose turned a quarter turn (head to the left), eyes closed.
    private func fallenRows() -> [String] {
        let src = rows(.idle0).map { Array($0) }
        return (0..<Self.width).map { y in
            String((0..<Self.height).map { x -> Character in
                let ch = src[x][Self.width - 1 - y]
                return closedEyes[ch] ?? ch
            })
        }
    }
}

// MARK: - Hero sprite data

extension Sprites {
    // Upper layers face right; light comes from the top-left.
    static let heroWardenUpper: [String] = [
        "......kkkk......",
        "....kkPPRRk.....",
        "...kPRRrkkkkk...",
        "..kPRrkWWHHHHkk.",
        ".kPRkkWHHHHHHHhk",
        ".kRrkWHHHHHHHHhk",
        ".krkWHkkkkkkkkkk",
        ".kkkHkvvevvvevvk",
        "..kHhkkkkkkkkkkk",
        "..khhhHHHHHHhhdk",
        "...kkkkkkkkkkkk.",
        ".kWHHkCBmBbkWHk.",
        ".khhdkBBmBbkhdk.",
        "..kkknnnnnnkkk..",
        "....kBCBBbbk....",
    ]
    static let heroRangerUpper: [String] = [
        ".......kkkk.....",
        ".....kkGGGGk....",
        "..kkkGGHHHHHk...",
        ".kGGHHHHHHHHHk..",
        "kGHHHHHhhhhhhHk.",
        "khHHHhjjjjjjjjhk",
        ".khHhjsssssssshk",
        ".khHhjssessesshk",
        ".khhhjssessesshk",
        "..khhjqsssssqhk.",
        "..kGHHHHmHHHhhk.",
        ".kGHHHHHHHHHhhjk",
        "..kkhkBBBBbkjkk.",
        "...knnnnmnnnnk..",
        "....kBBBBbbbk...",
    ]
    static let heroPyroUpper: [String] = [
        "...kkk..........",
        "..kPRRk.........",
        "..kkkPRk........",
        "....kPRRk.......",
        "....kPRRrk......",
        "...kPRRRrrk.....",
        "..kYYYyyyyyk....",
        ".kPPRRRRRRRRRkk.",
        "kRRRRRRRRRRRrrrk",
        ".kkkkkkkkkkkkkk.",
        "..kAAsnnsnnssk..",
        "..kaAssssssssk..",
        "...kkqsssssqk...",
        "..kDCyYYyyCcxk..",
        ".kDCCCyyyCCccxk.",
    ]
    static let heroTinkerUpper: [String] = [
        ".....kk.........",
        "...kkQOkkkk.....",
        "..kOQQQOOOOkk...",
        ".kOOQOOOOOOOOk..",
        ".kOOOOOOOOOOOok.",
        "kOoOkmmmkkmmmkk.",
        "koSSmwggmmwggmSk",
        "kooSmggGmmggGmSk",
        ".koSkmmmkkmmmkk.",
        ".kossssssssssk..",
        "..kkqsssssqkk...",
        "..kSSkOOOOkSSk..",
        ".kSSSkOoOOkSStk.",
        "..kkknmnnnWnkk..",
        "....kOOooOOk....",
    ]
    static let heroBruteUpper: [String] = [
        "k..............k",
        "kwk..........kuk",
        ".kwk.kkkkkk.kuk.",
        ".kuwkJJIIIIkwuk.",
        "..kuJIIIIIIiuk..",
        "..kkIIIIIIIIikk.",
        "..kiiiiiJiiijjk.",
        "..kSskkkIkkksqk.",
        "..ksEeskIkEesqk.",
        "..kssssqIqsssqk.",
        "..kkqsssssssqkk.",
        ".kSskkqqqqqkkqsk",
        "kSsskBBbmmbBkssk",
        "kSsqkbBBMMBbkqqk",
        ".kkkkRRRRRRRkkk.",
    ]
    static let heroPhantomUpper: [String] = [
        "..kkk...........",
        "..kVUk..........",
        "...kVUkk........",
        "....kVUUkk......",
        "...kVVUUUUkk....",
        "..kVVUUUUUUUk...",
        "..kVUUuuuuuUUk..",
        ".kVUuvvvvvvvuUk.",
        ".kVUvvEvvvEvvUk.",
        ".kVUvvevvvevvUk.",
        ".kVUuvvvvvvvuuk.",
        "..kVUuuuuuuuuk..",
        ".kVUUUUmmUUUUuk.",
        ".kVUkUUUUUUkuuk.",
        ".kVUkUUUUUUkuzk.",
    ]
    // Leg layers (rows 15-17): stand, contact A, pass A, contact B, pass B.
    static let heroBootLegs: [[String]] = [
        [".....kllkLLk....", ".....kffkFFFk...", ".....kkkkkkkk..."],  // stand
        [".....kllkLLk....", "....kffk.kFFFk..", "....kkkk.kkkkk.."],  // contact A
        [".....kffkLLk....", ".....kkkkFFFk...", "........kkkkk..."],  // pass A
        [".....kllkLLk....", "....kFFFk.kffk..", "....kkkkk.kkkk.."],  // contact B
        [".....kllkFFk....", ".....kffkkkkk...", ".....kkkk......."],  // pass B
    ]
    static let heroRobeLegs: [[String]] = [
        [".kRRRRRRRRRRrrk.", "....kffkFFFk....", "................"],  // stand
        [".kRRRRRRRRRRrrk.", "...kffk..kFFFk..", "................"],  // contact A
        [".kRRRRRRRRRRrrk.", "......kFFFk.....", "................"],  // pass A
        [".kRRRRRRRRRRrrk.", "...kFFFk..kffk..", "................"],  // contact B
        [".kRRRRRRRRRRrrk.", ".....kffk.......", "................"],  // pass B
    ]
    static let heroVeilLegs: [[String]] = [
        ["..kVUUUUUUUuzk..", "..kuUkkUUukkzk..", "................"],  // stand
        ["..kVUUUUUUUuzk..", "..kkuUkkUukkzk..", "................"],  // contact A
        ["..kVUUUUUUUuzk..", "..kuUukkUUkkzzk.", "................"],  // pass A
        ["..kVUUUUUUUuzk..", "..kuUkkUUukkzk..", "................"],  // contact B
        ["..kVUUUUUUUuzk..", ".kuUkkUUukkuzk..", "................"],  // pass B
    ]

    // Skill icons and the Tinker sentry turret.
    static let heroIconAegis: [String] = [
        ".kkkkkkkkk.",
        "khhMMMMMMNk",
        "khCCBBBBbNk",
        "kMCBBBBBbNk",
        "kMBBBhBBbNk",
        "kMBBhhhBbNk",
        ".kMBBhBbNk.",
        ".kMBBBbbNk.",
        "..kMBbbNk..",
        "...kMNNk...",
        "....kkk....",
    ]
    static let heroIconStep: [String] = [
        "kk...kk....",
        "khk..khk...",
        "kAhk.kAhk..",
        ".kAhk.kAhk.",
        "..kAAk.kAAk",
        ".kaAk.kaAk.",
        "kaak.kaak..",
        "kak..kak...",
        "kk...kk....",
    ]
    static let heroIconNova: [String] = [
        "....k......",
        "...kyk.....",
        "...kyyk.k..",
        "..kyYyk.kk.",
        "..kyYYykyk.",
        ".kyYYhYyyk.",
        ".kyYhhhYyk.",
        "kyYhhwhhYyk",
        "kyYhwwwhYyk",
        ".kyYhhhYyk.",
        "..kkyyyykk.",
        "....kkkk...",
    ]
    static let heroIconFist: [String] = [
        ".kkkkkkkk...",
        "kSSkSSkSSkk.",
        "ksskSskSskSk",
        "kqskqskqsksk",
        "kkkkkkkkkksk",
        "kSSSSSSqksqk",
        "ksssssssssqk",
        ".ksssssssqk.",
        "..kqssssqk..",
        "...kkkkkk...",
    ]
    static let heroIconHourglass: [String] = [
        "kkkkkkkkk",
        "kMMMMMMNk",
        ".kwgggGk.",
        ".kwggGGk.",
        "..kwgGk..",
        "...kgk...",
        "..kw.Gk..",
        ".kw.g.Gk.",
        ".kwgggGk.",
        "kMMMMMMNk",
        "kkkkkkkkk",
    ]
    static let heroTurret: [String] = [
        "....kkkkk.....",
        "...kWWWSSk....",
        "..kWSSSSSSkkkk",
        "..kWSSSgGSkMMk",
        "..kSSSSGGtkmmk",
        "..kOOOOOOOkkkk",
        "..kotttttok...",
        "...kkkMkkk....",
        "....kSMtk.....",
        "...kSktkSk....",
        "..kSk.k.kSk...",
        "..kk.....kk...",
    ]
}
