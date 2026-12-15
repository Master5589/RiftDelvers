import Foundation

// Sunken Grotto bestiary art (original designs): a flooded sea cave of crabs, eels, puffers and squid.
extension EnemyArt {
    // MARK: Tide Crab (charges sideways)
    static let tideCrabPal: [Character: UInt32] = ["k": ink, "B": 0xd8503a, "h": 0xff8a6a, "b": 0x8a2a20, "C": 0xe86a4a,
                                                   "e": 0xffffff, "p": ink]
    static let tideCrab = ol([
        "..C........C..",
        ".CC........CC.",
        ".CC.ee..ee.CC.",
        "..C.pe..pe.C..",
        "...BBBBBBBB...",
        "..BhhBBBBBBb..",
        ".BBBBBBBBBBbb.",
        "..b.b.bb.b.b..",
        ".b..b....b..b.",
    ])
    static let tideCrab2 = ol([
        ".C..........C.",
        ".CC........CC.",
        "..CC.ee..eeCC.",
        "..C..pe..pe.C.",
        "...BBBBBBBB...",
        "..BhhBBBBBBb..",
        ".BBBBBBBBBBbb.",
        ".b..b.bb.b..b.",
        "..b.b....b.b..",
    ])

    // MARK: Lantern Eel (keeps its distance, curving shots)
    static let lanternEelPal: [Character: UInt32] = ["k": ink, "B": 0x2a7a8a, "h": 0x5ac0c8, "b": 0x164a56, "a": 0x5affd8,
                                                     "A": 0xe0fff8, "e": 0xffff8a, "p": ink]
    static let lanternEel = ol([
        "..............aA",
        "..BBBBBB.....a..",
        ".BhhhhhBB...a...",
        "BBepBBBBBBBBB...",
        ".BBBBbbbbbbbBBb.",
        "..bbb.....bbbbbb",
        "............bb..",
    ])
    static let lanternEel2 = ol([
        "...............A",
        "..BBBBBB.....aa.",
        ".BhhhhhBB...a...",
        "BBepBBBBBBBBB...",
        ".BBBBbbbbbbbBBb.",
        "..bbbb...bbbbb..",
        "...........bbb..",
    ])

    // MARK: Bubble Puffer (rooted; bursts rings of bubbles)
    static let bubblePufferPal: [Character: UInt32] = ["k": ink, "B": 0xe8c84a, "h": 0xfff0a0, "b": 0xa8842a, "s": 0xf4f0e0,
                                                       "e": 0xffffff, "p": ink, "m": 0x7a3a1a]
    static let bubblePuffer = ol([
        "....s..s....",
        "..sBBBBBBs..",
        ".BhhBBBBBBB.",
        "sBhBBBBBBBBs",
        "BBepBBBBepBB",
        "BBppBBBBppBB",
        "sBBBBmmBBBbs",
        ".BBBBBBBBbb.",
        "..bBBBBBbb..",
        "...s.bb.s...",
    ])
    static let bubblePuffer2 = ol([
        "...s....s...",
        ".sBBBBBBBBs.",
        "sBhhBBBBBBBs",
        "BBhBBBBBBBBB",
        "BBepBBBBepBB",
        "BBppBBBBppBB",
        "BBBBBmmBBBbb",
        "sBBBBBBBBbbs",
        ".bbBBBBBbbb.",
        "..s..bb..s..",
    ])

    // MARK: Reef Squid (lobs ink that pools on the floor)
    static let reefSquidPal: [Character: UInt32] = ["k": ink, "B": 0xb05ac8, "h": 0xe0a0f0, "b": 0x6a2a80, "e": 0xffffff, "p": ink]
    static let reefSquid = ol([
        "....BB....",
        "...BhhB...",
        "..BhhBBB..",
        ".BBBBBBBb.",
        ".BepBBepb.",
        ".BppBBppb.",
        ".BBBBBBBb.",
        "..bBbBbb..",
        ".b.b.b.b..",
        "b..b..b.b.",
        "...b....b.",
    ])
    static let reefSquid2 = ol([
        "....BB....",
        "...BhhB...",
        "..BhhBBB..",
        ".BBBBBBBb.",
        ".BepBBepb.",
        ".BppBBppb.",
        ".BBBBBBBb.",
        "..bBbBbb..",
        "..b.b.bb..",
        ".b.b..b.b.",
        ".b...b..b.",
    ])

    // MARK: Boss - the Coral Leviathan
    static let leviathanPal: [Character: UInt32] = ["k": ink, "c": 0xff8a9a, "C": 0xffc0c8, "B": 0x2a8a8a, "h": 0x6ad8c8,
                                                    "b": 0x145a5a, "E": 0xffffa0, "e": 0xd8d850, "m": 0x0a1e22, "w": 0xf4f0e0,
                                                    "r": 0xd85a6a, "F": 0x1f6a6a]
    static let leviathan = ol([
        "....c.....c......c......",
        "...cCc...cCc....cCc.....",
        "....c.c.cCc.c..cCc......",
        ".....cCcCCcCc.cCcc......",
        "......BBBBBBBBBBBB......",
        "....BBhhhhBBBBBBBBBB....",
        "...BhhhBBBBBBBBBBBBBB...",
        "..BhhBBBBBBBBBBBBBBBBb..",
        ".BBBBEeBBBBBBBBBBeEBBbb.",
        ".BBBBeeBBBBBBBBBBeeBBbb.",
        "BBBBBBBBBBBBBBBBBBBBBbbb",
        "BBmmmmmmmmmmmmmmmmmmBbbb",
        "BmwmwmwmwmwmwmwmwmwmmBbb",
        "BmmmmmmmrrrrrrmmmmmmmBbb",
        ".BmwmwmwmwmwmwmwmwmwBbb.",
        ".BBmmmmmmmmmmmmmmmmBBbb.",
        "..bBBBBBBBBBBBBBBBBBbb..",
        "...bbbFFbbbbbbbbFFbbb...",
        "....F..F........F..F....",
    ])
    static let leviathan2 = ol([
        "...c......c.......c.....",
        "..cCc....cCc.....cCc....",
        "...c.c..cCc.c...cCc.....",
        ".....cCcCCcCc.cCcc......",
        "......BBBBBBBBBBBB......",
        "....BBhhhhBBBBBBBBBB....",
        "...BhhhBBBBBBBBBBBBBB...",
        "..BhhBBBBBBBBBBBBBBBBb..",
        ".BBBBEeBBBBBBBBBBeEBBbb.",
        ".BBBBeeBBBBBBBBBBeeBBbb.",
        "BBBBBBBBBBBBBBBBBBBBBbbb",
        "BBmwmwmwmwmwmwmwmwmwBbbb",
        "BmmmmmmmmmmmmmmmmmmmmBbb",
        "BmmmmmmrrrrrrrrmmmmmmBbb",
        "BmmmmmmmmmmmmmmmmmmmmBbb",
        ".BmwmwmwmwmwmwmwmwmwBbb.",
        "..bBBBBBBBBBBBBBBBBBbb..",
        "...bbFFbbbbbbbbbbFFbb...",
        "...F..F..........F..F...",
    ])
}
