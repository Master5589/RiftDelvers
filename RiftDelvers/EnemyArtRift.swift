import Foundation

// Rift Core bestiary art (original designs).
extension EnemyArt {
    // MARK: Rift Slime (splits into Rift Motes)
    static let riftSlimePal: [Character: UInt32] = ["k": 0x0a0614, "B": 0x7a4ae0, "h": 0xc0a0ff, "b": 0x4a2a9a, "a": 0xff5ad8,
                                                    "s": 0xffffff, "e": 0xffffff, "p": 0x1a0a30]
    static let riftSlime = ol([
        "..a......a..",
        "...a....a...",
        "...hBBBBb...",
        ".hhBBBBBBBb.",
        ".hBBsBBBBBb.",
        "hBepBBBBepBb",
        "BBppBBBsppbb",
        "BBBBBBBBBBbb",
        "bBsBBBBBBbbb",
        ".bbbbbbbbbb.",
    ])
    static let riftSlime2 = ol([
        "............",
        ".a........a.",
        "..a......a..",
        "..hhBBBBBb..",
        "hhBBsBBBBBbb",
        "hBepBBBBepBb",
        "BBppBBBsppbb",
        "BBBBBBBBBBbb",
        "bBsBBBBBBbbb",
        "bbbbbbbbbbbb",
    ])

    // MARK: Rift Mote (child)
    static let riftMotePal: [Character: UInt32] = ["k": 0x0a0614, "B": 0xc0a0ff, "h": 0xffffff, "b": 0x6a4ab0, "p": 0x1a0a30]
    static let riftMote = ol([
        "...hB...",
        "..hBBb..",
        ".hBBBBb.",
        "hBpBBpBb",
        "BBBBBBbb",
        ".bBBBBb.",
        "..bBBb..",
        "...bb...",
    ])

    // MARK: Void Watcher (flyer)
    static let voidWatcherPal: [Character: UInt32] = ["k": 0x0a0614, "B": 0x3c2660, "h": 0x6a4aa0, "b": 0x1e1238, "w": 0xf0e8ff,
                                                      "W": 0xb8a8d8, "a": 0xff5ad8, "p": 0x1a0a30, "t": 0x5a3a8a]
    static let voidWatcher = ol([
        "....hBBBBb....",
        "..hBBBBBBBBb..",
        ".hBBwwwwwwBBb.",
        ".BBwwwwwwwwBb.",
        "hBwwwaaaawwWBb",
        "hBwwaappaawWBb",
        "hBwwaappaawWBb",
        "BBwwwaaaaWWWbb",
        ".BBwwwwwWWWbb.",
        ".bBBWWWWWWBbb.",
        "..bbBBBBBBbb..",
        "..t.t.tt.t.t..",
        ".t..t.t..t..t.",
        ".t...t....t...",
    ])
    static let voidWatcher2 = ol([
        "....hBBBBb....",
        "..hBBBBBBBBb..",
        ".hBBwwwwwwBBb.",
        ".BBwwwwwwwwBb.",
        "hBwwwaaaawwWBb",
        "hBwwaappaawWBb",
        "hBwwaappaawWBb",
        "BBwwwaaaaWWWbb",
        ".BBwwwwwWWWbb.",
        ".bBBWWWWWWBbb.",
        "..bbBBBBBBbb..",
        "..t.t.tt.t.t..",
        "..t.t..t.t.t..",
        "...t..t...t...",
    ])

    // MARK: Shard Stalker (dasher)
    static let shardStalkerPal: [Character: UInt32] = ["k": 0x0a0614, "C": 0x4a2a8a, "h": 0x8a6ae0, "c": 0x24144a, "w": 0xf0e8ff,
                                                       "p": 0xff5ad8, "W": 0x5af0ff, "V": 0x2a9ab0]
    static let shardStalker = ol([
        "......hC......",
        ".....hCCc.....",
        "....hCCCCc....",
        "W..hCCCCCCc..V",
        "WW.CCwwwwCC.VV",
        "WWWCwwppwwCVVV",
        ".WWCCwwwwCCVV.",
        "..WCCCCCCCCV..",
        "...cCCCCCCc...",
        "....cCCCCc....",
        ".....cCCc.....",
        "......cc......",
    ])
    static let shardStalker2 = ol([
        "......hC......",
        ".....hCCc.....",
        "W...hCCCCc...V",
        "WW.hCCCCCCc.VV",
        "WWWCCwwwwCCVVV",
        ".WWCwwppwwCVV.",
        "..WCCwwwwCCV..",
        "...CCCCCCCC...",
        "...cCCCCCCc...",
        "....cCCCCc....",
        ".....cCCc.....",
        "......cc......",
    ])

    // MARK: Null Prism (twin sweeping beams)
    static let nullPrismPal: [Character: UInt32] = ["k": 0x0a0614, "C": 0x8a6ad8, "h": 0xe0d0ff, "c": 0x4a2a8a, "a": 0xff5ad8,
                                                    "A": 0xffffff]
    static let nullPrism = ol([
        "......hc......",
        ".....hCCc.....",
        ".....hCCc.....",
        "....hCCCCc....",
        "....hCaaCc....",
        "...hCaAAaCc...",
        "...hCCaaCCc...",
        "..hCCCCCCCCc..",
        "..hCCCCCCCCc..",
        ".hCCCCCCCCCCc.",
        "cccccccccccccc",
    ])
    static let nullPrism2 = ol([
        "......hc......",
        ".....hCCc.....",
        ".....hCCc.....",
        "....hCaaCc....",
        "....hCAACc....",
        "...hCaAAaCc...",
        "...hCCAACCc...",
        "..hCCCaaCCCc..",
        "..hCCCCCCCCc..",
        ".hCCCCCCCCCCc.",
        "cccccccccccccc",
    ])

    // MARK: Void Jelly (orbiter)
    static let voidJellyPal: [Character: UInt32] = ["k": 0x0a0614, "J": 0x5ad0e0, "h": 0xc8fbff, "j": 0x2a8aa8, "a": 0xffffff,
                                                    "p": 0x1a0a30, "f": 0x8a5aff, "t": 0x8a5aff, "T": 0xc0a0ff]
    static let voidJelly = ol([
        "....hJJJJj....",
        "..hJJJJJJJJj..",
        ".hJJaJJJJJJJj.",
        ".hJJJJJJJJaJj.",
        "hJJJpJJJJpJJjj",
        "hJJJJJJJJJJJjj",
        "JfJfJfJfJfJfJj",
        ".t.T.t..t.T.t.",
        ".t.T.t..t.T.t.",
        "..tT..t.t.T...",
        "..t..t...tT...",
        "...t.t...t....",
    ])
    static let voidJelly2 = ol([
        "....hJJJJj....",
        "..hJJJJJJJJj..",
        ".hJJaJJJJJJJj.",
        ".hJJJJJJJJaJj.",
        "hJJJpJJJJpJJjj",
        "hJJJJJJJJJJJjj",
        "JfJfJfJfJfJfJj",
        ".t.T.t..t.T.t.",
        "..tT.t..t.Tt..",
        "..t.t...t..T..",
        "...t.t..t.t...",
        "...t..t..t....",
    ])

    // MARK: Echo Phantom (ghost)
    static let echoPhantomPal: [Character: UInt32] = ["k": 0x0a0614, "V": 0x3a2a6a, "h": 0x6a5aa0, "v": 0x1e1440, "w": 0xf0e8ff,
                                                      "W": 0xb8a8d8, "p": 0xff5ad8, "m": 0x5af0ff, "a": 0x5af0ff]
    static let echoPhantom = ol([
        "....hVVv....",
        "...hVVVVv...",
        "..hVwwwwVv..",
        "..VwwwwwWVv.",
        "..VwpwwpWVv.",
        "..VwwwwWWVv.",
        "..VVwmmWVVv.",
        ".hVVVVVVVVv.",
        "hVVVVVVVVVvv",
        "VVaVVVVVaVvv",
        "VVVVVVVVVvvv",
        ".VvVVvVVvVv.",
        ".v.vV.vV.v..",
        "....v..v....",
    ])
    static let echoPhantom2 = ol([
        "....hVVv....",
        "...hVVVVv...",
        "..hVwwwwVv..",
        "..VwwwwwWVv.",
        "..VwpwwpWVv.",
        "..VwwwwWWVv.",
        "..VVwmmWVVv.",
        ".hVVVVVVVVv.",
        "hVVVVVVVVVvv",
        "VVaVVVVVaVvv",
        "VVVVVVVVVvvv",
        ".vVVvVVvVVv.",
        "..vV.vV.vv..",
        "...v..v.....",
    ])

    // MARK: Rift Herald (summoner)
    static let riftHeraldPal: [Character: UInt32] = ["k": 0x0a0614, "O": 0x5a3a9a, "h": 0x9a7ae0, "o": 0x2a1a5a, "a": 0xff5ad8,
                                                     "A": 0xffffff, "f": 0x9a7ae0]
    static let riftHerald = ol([
        "....hO....",
        "...hOOo...",
        "...hOOo...",
        "..hOOOOo..",
        "..hOaaOo..",
        "..hOAaOo..",
        "..hOaaOo..",
        "..hOOOOo..",
        "..hOOOOo..",
        ".hOOOOOOo.",
        ".hOOOOOOo.",
        "..oooooo..",
        "..........",
        ".f......f.",
        "....ff....",
    ])
    static let riftHerald2 = ol([
        "....hO....",
        "...hOOo...",
        "...hOOo...",
        "..hOOOOo..",
        "..hOaaOo..",
        "..hOaAOo..",
        "..hOaaOo..",
        "..hOOOOo..",
        "..hOOOOo..",
        ".hOOOOOOo.",
        ".hOOOOOOo.",
        "..oooooo..",
        "f........f",
        "..........",
        "...ff.....",
    ])

    // MARK: Prism Bulwark (shield-bearer crab)
    static let prismBulwarkPal: [Character: UInt32] = ["k": 0x0a0614, "B": 0x6a4ab0, "h": 0xa88ae8, "b": 0x3a2a70, "C": 0x5af0ff,
                                                       "c": 0x2a9ab0, "e": 0xffffff, "l": 0x3a2a70]
    static let prismBulwark = ol([
        "..hC........Cc..",
        ".hCCc......hCCc.",
        ".CC.C......C.Cc.",
        "..Cc.hBBBBb.Cc..",
        "...ChBBBBBBbC...",
        "..hBBeBBBBeBBb..",
        ".hBBBBBBBBBBBbb.",
        "hBBBBBBBBBBBBBbb",
        ".bbBBBBBBBBBbbb.",
        "l.l.l.bbbb.l.l.l",
        ".l.l........l.l.",
    ])
    static let prismBulwark2 = ol([
        "..hC........Cc..",
        ".hCCc......hCCc.",
        ".CC.C......C.Cc.",
        "..Cc.hBBBBb.Cc..",
        "...ChBBBBBBbC...",
        "..hBBeBBBBeBBb..",
        ".hBBBBBBBBBBBbb.",
        "hBBBBBBBBBBBBBbb",
        ".bbBBBBBBBBBbbb.",
        ".l.l.lbbbbl.l.l.",
        "l.l..........l.l",
    ])
    static let prismShieldPal: [Character: UInt32] = ["k": 0x0a0614, "S": 0x5af0ff, "h": 0xe0ffff, "s": 0x2a9ab0, "r": 0xff5ad8]
    static let prismShield = ol([
        "..hS..",
        ".hSSs.",
        "hSSrSs",
        "hSrrSs",
        "hSSrSs",
        "hSSSSs",
        ".SSss.",
        "..ss..",
    ])

    // MARK: Gravity Well (curving shots)
    static let gravityWellPal: [Character: UInt32] = ["k": 0x0a0614, "V": 0x2a1a4a, "h": 0x5a3a8a, "v": 0x140a28, "a": 0xff5ad8,
                                                      "e": 0xffffff, "R": 0x5af0ff, "r": 0x2a9ab0]
    static let gravityWell = ol([
        "......hVVv......",
        "....hVVVVVVv....",
        "...hVVVVVVVVv...",
        "...VVVVaaVVVVv..",
        "..hVVVaeeaVVVvv.",
        "RRRRRRRRRRRRRRRr",
        "rRVVVVVaaVVVVvRr",
        "..vVVVVVVVVVvvv.",
        "...vVVVVVVVVvv..",
        "....vvVVVVvv....",
        "......vvvv......",
    ])
}
