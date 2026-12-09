import Foundation

// Mossy Crypt bestiary art (original designs).
extension EnemyArt {
    // MARK: Moss Slime (splits into Slimelets)
    static let mossSlimePal: [Character: UInt32] = ["k": ink, "B": 0x4f9a3c, "h": 0x8fd86a, "b": 0x2f6428, "a": 0x9ad84a, "A": 0xe0f8a0,
                                                    "e": 0xffffff, "p": ink, "m": 0x1e3a18]
    static let mossSlime = ol([
        ".....aA.....",
        "......a.....",
        "...hhBBBB...",
        ".hhhBBBBBBB.",
        ".hBBBBBBBBb.",
        "BhepBBBBepBb",
        "BBppBBBBppbb",
        "BBBBBmmBBBbb",
        "bBBBBBBBBbbb",
        ".bbbbbbbbbb.",
    ])
    static let mossSlime2 = ol([
        "............",
        ".....aA.....",
        "......a.....",
        "..hhhBBBBB..",
        "hhhBBBBBBBBb",
        "hBepBBBBepBb",
        "BBppBBBBppbb",
        "BBBBBmmBBBbb",
        "bBBBBBBBBBbb",
        "bbbbbbbbbbbb",
    ])

    // MARK: Slimelet (child)
    static let slimeletPal: [Character: UInt32] = ["k": ink, "B": 0x5aa846, "h": 0x9ae07a, "b": 0x2f6428, "a": 0x9ad84a, "p": ink]
    static let slimelet = ol([
        "....a...",
        "..hBBB..",
        ".hBBBBb.",
        "BBpBBpBb",
        "BBBBBBbb",
        ".bbbbbb.",
    ])
    static let slimelet2 = ol([
        "........",
        "....a...",
        ".hhBBBb.",
        "hBpBBpBb",
        "BBBBBBbb",
        "bbbbbbbb",
    ])

    // MARK: Bog Goblin
    static let bogGoblinPal: [Character: UInt32] = ["k": ink, "B": 0x7aa04a, "h": 0xb0d878, "b": 0x4e7432, "e": 0xffe066, "p": ink,
                                                    "w": 0xf4ecd8, "m": 0x3a1414, "c": 0x7a5034, "C": 0xa87650, "a": 0xe0b84a,
                                                    "d": 0x4a3a2a, "f": 0x2a2018, "s": 0xc8a070]
    static let bogGoblin = ol([
        "....hhBBBB....",
        "B..hhBBBBBb..b",
        "BBhBBBBBBBBBbb",
        ".BBepBBBBepBb.",
        "..BppBBBBppb..",
        "...BwmmmmwB...",
        "....bbbbbb....",
        "...cCCccccc...",
        ".BkcCcccccckBs",
        ".bkcccaaccckbs",
        "...dddddddd..s",
        "...ff....ff...",
    ])
    static let bogGoblin2 = ol([
        "....hhBBBB....",
        "B..hhBBBBBb..b",
        "BBhBBBBBBBBBbb",
        ".BBepBBBBepBb.",
        "..BppBBBBppb..",
        "...BwmmmmwB...",
        "....bbbbbb....",
        "...cCCccccc...",
        ".BkcCcccccckBs",
        ".bkcccaaccckbs",
        "...dddddddd..s",
        "....ff..ff....",
    ])

    // MARK: Spore Shroom (stationary)
    static let sporeShroomPal: [Character: UInt32] = ["k": ink, "B": 0x8a4ab0, "h": 0xc08ae0, "b": 0x55287a, "w": 0xeadcff,
                                                      "g": 0x3a1c4a, "G": 0xb090b8, "S": 0xe8dcc0, "s": 0xa89878, "p": ink, "m": 0x5a2a3a]
    static let sporeShroom = ol([
        "....hBBB....",
        "..hhwBBBBB..",
        ".hwwBBBBwBB.",
        "hhwwBBBBBBBb",
        "hBBBBBwwBBbb",
        "BBBBBBwwBbbb",
        "bbBBBBBBbbbb",
        ".gGgGgGgGgG.",
        "...SSSSss...",
        "...SpSSps...",
        "...SSmmss...",
        "..SSSSSsss..",
    ])

    // MARK: Crypt Bat (flyer)
    static let cryptBatPal: [Character: UInt32] = ["k": ink, "B": 0x7a5aaa, "h": 0xa88ad0, "b": 0x45306a, "e": 0xff5a5a, "w": 0xf4eef4]
    static let cryptBat = ol([
        "B.....B..B.....B",
        "BB....hBBB....BB",
        "BbB..hBBBBB..BbB",
        "BbbB.BeBBeB.BbbB",
        "BbbbBBBBBBBBbbbB",
        ".bbbbBBwwBBbbbb.",
        "..bb..BBBB..bb..",
        ".......BB.......",
        "................",
    ])
    static let cryptBat2 = ol([
        "......B..B......",
        "......hBBB......",
        "....BhBBBBBB....",
        "..BbBBeBBeBBbB..",
        ".BbbBBBBBBBBbbB.",
        "BbbbbBBwwBBbbbbB",
        "Bbbb..BBBB..bbbB",
        "Bbb....BB....bbB",
        "Bb............bB",
    ])

    // MARK: Goblin Shaman (healer)
    static let goblinShamanPal: [Character: UInt32] = ["k": ink, "B": 0x6a9a4a, "h": 0x9aca6a, "b": 0x3e6a2e, "e": 0x9affa0,
                                                       "w": 0xe8dcc0, "m": 0x2a1010, "c": 0x5a3a6a, "C": 0x8a5a9a, "d": 0x3a2448,
                                                       "a": 0xd8b048, "s": 0x8a5a3a, "A": 0xc8ffc0, "f": 0x2a1a10]
    static let goblinShaman = ol([
        "..B......B...A..",
        "..BB....BB..AAa.",
        "..BhBBBBBB..Aaa.",
        ".BhBBBBBBBb..a..",
        ".BBeeBBeeBb..s..",
        "..BBwmmwBb...s..",
        "...bbbbbb....s..",
        "..cwcwcwcc..BsB.",
        ".cCccccccccCBsB.",
        ".cCcccccccd..s..",
        "cCcccccccccd.s..",
        "cCcccaaccccd.s..",
        "cCcccccccccd.s..",
        "dddddddddddd.s..",
        ".ff......ff..s..",
    ])

    // MARK: Mire Spitter (lobber)
    static let mireSpitterPal: [Character: UInt32] = ["k": ink, "B": 0x5a8a5a, "h": 0x8abc7a, "b": 0x355a3a, "e": 0xfff2a8, "p": ink,
                                                      "m": 0x2a1a1a, "C": 0xd0d098, "c": 0x9a9a6a]
    static let mireSpitter = ol([
        "..hBB....BBb..",
        ".hBepB..BepBb.",
        ".BBppBBBBppBb.",
        "hBBBBBBBBBBBbb",
        "BBBmmmmmmmmBbb",
        "BBcCCCCCCCCcbb",
        "bBcCCCCCCCCcbb",
        ".bBccccccccBb.",
        ".BBbbbbbbbbbB.",
        "BBB........BBB",
    ])
    static let mireSpitter2 = ol([
        "..............",
        "..hBB....BBb..",
        ".hBepB..BepBb.",
        "hBBppBBBBppBbb",
        "BBmmmmmmmmmmBb",
        "BcCCCCCCCCCCcb",
        "bcCCCCCCCCCCcb",
        "bBccccccccccBb",
        ".BBbbbbbbbbbB.",
        "BBB........BBB",
    ])

    // MARK: Tomb Grub (burrower)
    static let tombGrubPal: [Character: UInt32] = ["k": ink, "B": 0xd8c8a0, "h": 0xf4ecd0, "b": 0x9a8a68, "d": 0x6a5a48,
                                                   "C": 0x8a5a3a, "c": 0x5a3a26, "H": 0xb07a50, "e": 0xff5a3a, "w": 0xf4ecd8]
    static let tombGrub = ol([
        "...hhB..hhBB.....",
        "..hBBBbhBBBBb.HC.",
        ".hBBBBbBBBBBbHCCc",
        "hBBBBBbBBBBBbCeCc",
        "BBBBBBbBBBBBbCCCw",
        "bBBBBBbbBBBBbccw.",
        ".bbbbbddbbbbbdc..",
        "..d.d...d.d......",
    ])
    static let tombGrub2 = ol([
        ".................",
        "...hhB..hhBB..HC.",
        ".hhBBBbhBBBBbHCCc",
        "hBBBBBbBBBBBbCeCc",
        "BBBBBBbBBBBBbCCCw",
        "bBBBBBbbBBBBbccw.",
        ".bbbbbddbbbbbdc..",
        ".d.d...d.d.d.....",
    ])

    // MARK: Mourning Shade (ghost)
    static let mourningShadePal: [Character: UInt32] = ["k": 0x1a2030, "B": 0xb8d8e0, "h": 0xf0fcff, "b": 0x7898b0, "d": 0x50688a,
                                                        "e": 0x1a2030, "a": 0x9affe8]
    static let mourningShade = ol([
        "....hhBB....",
        "..hhBBBBBb..",
        ".hBBBBBBBBb.",
        ".hBeeBBeeBb.",
        "hBBeaBBeaBBb",
        "hBBBBBBBBBbb",
        "BBBBBeeBBBbb",
        "BBBBBBBBBbbb",
        "bBBBBBBBbbbd",
        "bBbBBbbBbbdd",
        ".b.bb.dbb.d.",
    ])
    static let mourningShade2 = ol([
        "....hhBB....",
        "..hhBBBBBb..",
        ".hBBBBBBBBb.",
        ".hBeeBBeeBb.",
        "hBBeaBBeaBBb",
        "hBBBBBBBBBbb",
        "BBBBBeeBBBbb",
        "BBBBBBBBBbbb",
        "bBBBBBBBbbbd",
        "BbbBBbBbbdbd",
        "b.bb.bb.dd..",
    ])

    // MARK: Hungry Urn (mimic) - disguise and awake frames
    static let hungryUrnPal: [Character: UInt32] = ["k": ink, "B": 0x8a6a8a, "h": 0xc0a0b8, "b": 0x5a3e5a, "a": 0xd8b048, "A": 0xffe890,
                                                    "m": 0x2a0a14, "w": 0xf4ecd8, "t": 0xe04a6a, "e": 0xffe066, "g": 0x5a8a4a]
    static let hungryUrnSleep = ol([
        "...hBBBBb...",
        "....bbbb....",
        "...aAaaaa...",
        "..hBBBBBBb..",
        ".hBBBBBBBBb.",
        "hBBgBBBBgBBb",
        "hBBBBBBBBBbb",
        "BaAaaaaaaaab",
        "BBBBBBBBBBbb",
        "bBBBBBBBBbbb",
        ".bbBBBBBbbb.",
        "...bbbbbb...",
    ])
    static let hungryUrn = ol([
        "..hBBBBBBb..",
        "..wbwbbwbw..",
        "..mmmmmmmm..",
        ".hmmmttmmmb.",
        ".hwmmmmmmwb.",
        "hBBwBwwBwBBb",
        "hBBBeBBeBBbb",
        "BaAaaaaaaaab",
        "BBBBBBBBBBbb",
        "bBBBBBBBBbbb",
        ".bbBBBBBbbb.",
        "..b.bbbb.b..",
    ])

    // MARK: Barrow Guard (shield-bearer)
    static let barrowGuardPal: [Character: UInt32] = ["k": ink, "B": 0x7a7890, "h": 0xb0aec4, "b": 0x4c4a60, "e": 0x9affe8,
                                                      "c": 0x6a3a3a, "C": 0x9a5a4a, "d": 0x2e2a3a, "a": 0xd8b048]
    static let barrowGuard = ol([
        "....hhB.....",
        "...hBBBBb...",
        "..hBBBBBBb..",
        "..BddddddB..",
        "..BdedeedB..",
        "..bBBBBBBb..",
        ".cCCBaaBCCc.",
        "cCChBBBBbCCc",
        "cCCBBBBBBCcc",
        "cCcbBBBBbccc",
        ".cc.dddd.cc.",
        "....dd.dd...",
    ])
    static let barrowGuard2 = ol([
        "....hhB.....",
        "...hBBBBb...",
        "..hBBBBBBb..",
        "..BddddddB..",
        "..BdedeedB..",
        "..bBBBBBBb..",
        ".cCCBaaBCCc.",
        "cCChBBBBbCCc",
        "cCCBBBBBBCcc",
        "cCcbBBBBbccc",
        ".cc.dddd.cc.",
        "...dd..dd...",
    ])
    // Tombstone shield carried in front (separate sprite)
    static let slabShieldPal: [Character: UInt32] = ["k": ink, "S": 0x9a98aa, "h": 0xd0cee0, "s": 0x605e74, "r": 0x9affe8]
    static let slabShield = ol([
        ".hSSs.",
        "hSSSSs",
        "hSrrSs",
        "hSSrSs",
        "hSrSSs",
        "hSSSSs",
        "SSSSss",
        "ssssss",
    ])

    // MARK: Sporemother (summoner)
    static let sporemotherPal: [Character: UInt32] = ["k": ink, "B": 0xc8a8d0, "h": 0xf0e0f4, "b": 0x8a6a98, "d": 0x5a4068,
                                                      "o": 0x3a1c4a, "a": 0xd86aff, "e": 0xffe066, "p": ink, "m": 0x4a1a3a, "g": 0x5a9a4a, "G": 0x8ad06a]
    static let sporemother = ol([
        ".....hhBBB......",
        "...hhBBoBBBb....",
        "..hBBBBBBBBBob..",
        ".hBoBBBBBBBBBbb.",
        ".hBBBBBBBoBBBbb.",
        "hBBBBepBBBBepBbb",
        "hBBBBppBBBBppbbb",
        "BBoBBBBBBBBBBbbb",
        "BBBBBBBmmmBBbobb",
        "bBBBBBBBBBBBbbbd",
        ".bbBBBBBBBBbbbd.",
        "gGgbbbbbbbbbdgGg",
        ".gGgGg.gGg.gGgg.",
    ])
    static let sporemother2 = ol([
        "................",
        ".....hhBBB......",
        "..hhhBBoBBBbb...",
        ".hBBBBBBBBBBob..",
        "hBoBBBBBBBBBBbb.",
        "hBBBBepBBBBepBbb",
        "hBBBBppBBBBppbbb",
        "BBoBBBBBBBBBBbbb",
        "BBBBBBBmmmBBbobb",
        "bBBBBBBBBBBBbbbd",
        "bbbBBBBBBBBbbbdd",
        "gGgbbbbbbbbbdgGg",
        ".gGgGg.gGg.gGgg.",
    ])

    // MARK: Spore Pup (summoned child)
    static let sporePupPal: [Character: UInt32] = ["k": ink, "B": 0xd86aff, "h": 0xf0b8ff, "b": 0x8a3ab0, "w": 0xfff0ff,
                                                   "S": 0xe8dcc0, "s": 0xa89878, "p": ink]
    static let sporePup = ol([
        "..hBBB..",
        ".hwBBwB.",
        "hBBBBBbb",
        "bbbbbbbb",
        "..SpSp..",
        "..SSss..",
        "..s..s..",
    ])
    static let sporePup2 = ol([
        "..hBBB..",
        ".hwBBwB.",
        "hBBBBBbb",
        "bbbbbbbb",
        "..SpSp..",
        "..SSss..",
        ".s....s.",
    ])

    // MARK: Bloat Tick (exploder)
    static let bloatTickPal: [Character: UInt32] = ["k": ink, "B": 0xa84a6a, "h": 0xe08aa0, "b": 0x6a2a44, "d": 0x3e1a2a,
                                                    "e": 0xffe066, "p": ink, "v": 0xff9ab8, "l": 0x3a2a2a]
    static let bloatTick = ol([
        "...hhBBBb...",
        ".hhBBvBBBbb.",
        "hBBvBBBBvBbb",
        "hBBBBBBBBBbb",
        "BBBvBBBBBvbb",
        "bBBBBBBBBbbd",
        ".bbBBBBBbbd.",
        "l.bbepepbb.l",
        ".l.dddddd.l.",
        "l.l......l.l",
    ])
    static let bloatTick2 = ol([
        "............",
        "..hhhBBBbb..",
        "hhBBvBBBBbbb",
        "hBBvBBBBvBbb",
        "BBBBBBBBBBbb",
        "bBBvBBBBBvbd",
        "bbbBBBBBbbdd",
        ".l.bepepb.l.",
        "l.ldddddd.l.",
        ".l.l....l.l.",
    ])
}
