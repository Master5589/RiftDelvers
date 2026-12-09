import Foundation

// Ember Forge bestiary art (original designs).
extension EnemyArt {
    // MARK: Magma Slime (splits into Magma Droplets)
    static let magmaSlimePal: [Character: UInt32] = ["k": 0x1a0806, "B": 0xa23e24, "h": 0xd86e3a, "b": 0x5a1e12, "a": 0xffa03a,
                                                     "A": 0xfff2a8, "e": 0xffe066, "p": 0x2a0a06]
    static let magmaSlime = ol([
        "....a..A....",
        "...aA.aAa...",
        "..hBBaBBBb..",
        ".hBBBBBBaBb.",
        "hBBaBBBBBBbb",
        "BBepBBBBepbb",
        "BBppBaBBppbb",
        "BaBBBBBBBBab",
        "bBBBBaaBBbbb",
        ".bbbbbbbbbb.",
    ])
    static let magmaSlime2 = ol([
        "............",
        "...A..a.....",
        "..aAa.aAa...",
        ".hhBBaBBBbb.",
        "hBBaBBBBaBbb",
        "BBepBBBBepbb",
        "BBppBaBBppbb",
        "BaBBBBBBBBab",
        "bBBBBaaBBbbb",
        "bbbbbbbbbbbb",
    ])

    // MARK: Magma Droplet (child)
    static let magmaDropPal: [Character: UInt32] = ["k": 0x1a0806, "B": 0xd8502a, "h": 0xff9a4a, "b": 0x8a2a14, "a": 0xffd23a,
                                                    "A": 0xfff2a8, "p": 0x3a0a06]
    static let magmaDrop = ol([
        "...aA...",
        "..hBBb..",
        ".hBBBBb.",
        "hBpBBpBb",
        "BBBaaBbb",
        ".bbbbbb.",
    ])
    static let magmaDrop2 = ol([
        "...A....",
        "..haBb..",
        ".hBBBBb.",
        "hBpBBpBb",
        "BBBaaBbb",
        "bbbbbbbb",
    ])

    // MARK: Fire Imp
    static let fireImpPal: [Character: UInt32] = ["k": 0x1a0806, "B": 0xd8483a, "h": 0xff8a6a, "b": 0x8a2a24, "w": 0xf0d8a8,
                                                  "e": 0xffe066, "W": 0x5a1a2a, "V": 0x8a2a3a, "m": 0x3a0a0a]
    static let fireImp = ol([
        "..w........w..",
        "..ww.hBBb.ww..",
        "...whBBBBbw...",
        "W..hBBBBBBb..W",
        "WV.BBeBBeBB.VW",
        "WVV.BBwwBB.VVW",
        "WVVVhBBBBbVVVW",
        ".WVVBBBBBBbVW.",
        "..W.BbBBBbb.W.",
        "....bB..Bb..b.",
        "....bb..bb..bb",
    ])
    static let fireImp2 = ol([
        "..w........w..",
        "..ww.hBBb.ww..",
        "...whBBBBbw...",
        "...hBBBBBBb...",
        "..WBBeBBeBBW..",
        ".WVVBBwwBBVVW.",
        "WVVVhBBBBbVVVW",
        "WVVVBBBBBBbVVW",
        "WVW.BbBBBbb.WW",
        "W...bB..Bb..b.",
        "....bb..bb..bb",
    ])

    // MARK: Burning Skull (exploder)
    static let burningSkullPal: [Character: UInt32] = ["k": 0x1a0806, "w": 0xe8dcc0, "W": 0xb0a080, "h": 0xffffff, "p": 0x2a0a06,
                                                       "e": 0xff6a2a, "a": 0xff6a2a, "A": 0xffd23a]
    static let burningSkull = ol([
        "..a..A..a...",
        "..aA.AA.aA..",
        ".aAAaAAaAAa.",
        ".aAhwwwwwAa.",
        "..hwwwwwwW..",
        ".hwwwwwwwwW.",
        ".wppwwwwppW.",
        ".wpewwwwepW.",
        ".WwwwppwwwW.",
        "..WwwwwwwW..",
        "..wpwpwpwW..",
        "...WWWWWW...",
    ])
    static let burningSkull2 = ol([
        "...a..a..A..",
        ".aA..aA.aA..",
        ".aAAaAAaAAa.",
        ".aAhwwwwwAa.",
        "..hwwwwwwW..",
        ".hwwwwwwwwW.",
        ".wppwwwwppW.",
        ".wpewwwwepW.",
        ".WwwwppwwwW.",
        "..WwwwwwwW..",
        "..wpwpwpwW..",
        "...WWWWWW...",
    ])

    // MARK: Forge Sentinel (ring shooter)
    static let forgeSentinelPal: [Character: UInt32] = ["k": 0x0a0a0e, "M": 0x5a5a6a, "h": 0x9a9aaa, "m": 0x2e2e3a, "a": 0xff8a2a,
                                                        "A": 0xffd23a, "C": 0x9a6a2a, "c": 0x5a3a1a]
    static let forgeSentinel = ol([
        "......hMMm......",
        ".....hMMMMm.....",
        "....hMMMMMMm....",
        "....MaaaaaaM....",
        "....MMMaaMMm....",
        "....mMMMMMMm....",
        ".hMMMmmmmmmMMMm.",
        "hMMMMcCCCCcMMMMm",
        "hMMMmcCAACcmMMmm",
        ".mmm.cCaaCc.mmm.",
        "..Mm.cccccc.Mm..",
        "..mm.MMmmMM.mm..",
        ".....Mm..Mm.....",
        "....mmm..mmm....",
    ])

    // MARK: Cinder Mage (sniper)
    static let cinderMagePal: [Character: UInt32] = ["k": 0x1a0806, "R": 0x8a2a2a, "h": 0xb84a3a, "r": 0x5a1a1a, "m": 0x1a0806,
                                                     "e": 0xff6a2a, "g": 0xd8a03a, "a": 0xff8a2a, "A": 0xffe066, "s": 0x4a3a3a, "d": 0x2a1a1a]
    static let cinderMage = ol([
        "......a.......",
        ".....aA.....A.",
        ".....hR....aAa",
        "....hRRr....a.",
        "...hRRRRr...s.",
        "...RmmmmRr..s.",
        "..hRmeemRr..s.",
        "..hRmmmmRr..s.",
        ".hRRRRRRRRrhs.",
        "hRRgRRRRgRrhs.",
        "hRRRRggRRRr.s.",
        "hRRRRRRRRrr.s.",
        ".RRRRRRRRrr.s.",
        ".rrrrrrrrrr.s.",
        "..dd....dd....",
    ])

    // MARK: Slag Snail (leaves burning slag) - faces right
    static let slagSnailPal: [Character: UInt32] = ["k": 0x1a0806, "M": 0x4a3a3a, "h": 0x7a6464, "m": 0x2a1e1e, "a": 0xff8a2a,
                                                    "A": 0xffd23a, "B": 0xc87a4a, "b": 0x8a4a2a, "e": 0xffe066]
    static let slagSnail = ol([
        "....hMMMMm.......",
        "..hMMaaaaMMm.....",
        ".hMMaMMMMaMm..e.e",
        ".MMaMaAaMaMm..B.B",
        "hMMaMaMaMaMmm.BB.",
        "hMMaMaaMMaMm.BBBb",
        "MMMMaMMMaMMmBBBBb",
        "mMMMMaaaaMmBBBBbb",
        "BBBBBBBBBBBBBBbb.",
        "bbbbbbbbbbbbbbb..",
    ])
    static let slagSnail2 = ol([
        "....hMMMMm.......",
        "..hMMaaaaMMm..e.e",
        ".hMMaMMMMaMm..B.B",
        ".MMaMaAaMaMm..B.B",
        "hMMaMaMaMaMmm.BB.",
        "hMMaMaaMMaMm.BBBb",
        "MMMMaMMMaMMmBBBBb",
        "mMMMMaaaaMmBBBBbb",
        "BBBBBBBBBBBBBBBb.",
        ".bbbbbbbbbbbbbbb.",
    ])

    // MARK: Coal Beetle (dasher) - faces right
    static let coalBeetlePal: [Character: UInt32] = ["k": 0x0a080e, "C": 0x3a3440, "h": 0x6a6474, "c": 0x1e1a24, "a": 0xff8a2a,
                                                     "H": 0x4a4048, "j": 0x2a242c, "w": 0xd8c8a8, "W": 0xa89878, "e": 0xffd23a, "l": 0x1e1a24]
    static let coalBeetle = ol([
        ".............ww.",
        "............wW..",
        "....hCCCCc..wW..",
        "..hCCCCCCCCcwW..",
        ".hCCaCCcCCCHHW..",
        "hCCCCCaCcCHHHHe.",
        "CCaCCCCCcCcHHHH.",
        "cCCCCCaCCccHHj..",
        ".cccccccccchj...",
        "..l.l..l.l..l...",
        ".l..l..l..l..l..",
    ])
    static let coalBeetle2 = ol([
        ".............ww.",
        "............wW..",
        "....hCCCCc..wW..",
        "..hCCCCCCCCcwW..",
        ".hCCaCCcCCCHHW..",
        "hCCCCCaCcCHHHHe.",
        "CCaCCCCCcCcHHHH.",
        "cCCCCCaCCccHHj..",
        ".cccccccccchj...",
        ".l..l.l..l.l.l..",
        "l..l..l.l..l..l.",
    ])

    // MARK: Smelter Turret (sweeping laser)
    static let smelterPal: [Character: UInt32] = ["k": 0x1a0806, "M": 0x5a4a48, "h": 0x8a7a74, "m": 0x2e2426, "L": 0xffd23a,
                                                  "l": 0xfff2a8, "B": 0xc8902a, "b": 0x8a5a1a, "g": 0x2a1a1a, "a": 0xff6a2a, "s": 0x6a5a5a]
    static let smelter = ol([
        ".hs.........",
        ".hMm........",
        ".hMm.hMMMm..",
        ".MMmhMLLLMm.",
        "hMMMMLlLLLMm",
        "hMMMMLLLLLMm",
        "hMMMMMLLLMMm",
        "hBBBBBBBBBBb",
        "hMMggggggMMm",
        "hMMgagagagMm",
        "hMMggggggMMm",
        "MMMMMMMMMMmm",
        ".mm......mm.",
    ])

    // MARK: Sapper Bot (mine layer)
    static let sapperBotPal: [Character: UInt32] = ["k": 0x1a0806, "B": 0xc8902a, "h": 0xf2c94c, "b": 0x8a5a1a, "e": 0x7ef0ff,
                                                    "E": 0xffffff, "t": 0x3a3440, "T": 0x6a6474, "W": 0x6a6474, "a": 0xffd23a, "r": 0xff6a2a]
    static let sapperBot = ol([
        "......a.....",
        ".....rW.....",
        ".....W......",
        "...hBBBBb...",
        "..hBBBBBBb..",
        "..BEeeeeBb..",
        "..BeeeeeBb..",
        "..BBBBBBbb..",
        ".tttttttttt.",
        "tTtTtTtTtTtt",
        ".tttttttttt.",
    ])
    static let sapperBot2 = ol([
        "......r.....",
        ".....aW.....",
        ".....W......",
        "...hBBBBb...",
        "..hBBBBBBb..",
        "..BEeeeeBb..",
        "..BeeeeeBb..",
        "..BBBBBBbb..",
        ".tttttttttt.",
        "ttTtTtTtTtTt",
        ".tttttttttt.",
    ])

    // MARK: Gilded Mimic (dormant coffer / awake)
    static let gildedMimicPal: [Character: UInt32] = ["k": 0x1a0806, "W": 0x9a5a2a, "h": 0xc8844a, "w": 0x6a3a1a, "G": 0xf2c94c,
                                                      "g": 0xb08a2a, "m": 0x2a0606, "t": 0xe04a6a, "T": 0xff8aa0, "f": 0xf4ecd8,
                                                      "e": 0xffe066, "p": 0x2a0606]
    static let gildedMimicSleep = ol([
        ".hWWWWWWWWWW.",
        "hWWWWWWWWWWWw",
        "GgGGGGGGGGGgG",
        "hWWWWgGgWWWWw",
        "hWWWWgggWWWWw",
        "hWWWWWWWWWWWw",
        "GgGGGGGGGGGgG",
        "wwwwwwwwwwwww",
    ])
    static let gildedMimic = ol([
        ".hWWWWWWWWWW.",
        "hWWeWWWWWeWWw",
        "GgGGGGGGGGGgG",
        "mfmfmfmfmfmfm",
        "mmmmmmmmmmmmm",
        "mmmmtTTtmmmmm",
        "mfmfmtTtmfmfm",
        "hWWWWgGgWWWWw",
        "hWWWWgggWWWWw",
        "GgGGGGGGGGGgG",
        "ww.wwwwwww.ww",
    ])

    // MARK: Ash Wraith (ghost)
    static let ashWraithPal: [Character: UInt32] = ["k": 0x120e14, "G": 0x6a6070, "h": 0xa89ab0, "g": 0x3a3440, "m": 0x1a1418,
                                                    "e": 0xff8a2a, "a": 0xffd23a]
    static let ashWraith = ol([
        "....hGGg....",
        "...hGGGGg...",
        "..hGmmmmGg..",
        "..GmemmemGg.",
        "..GmmmmmmGg.",
        ".hGGmmmmGGg.",
        "hGGGGGGGGGgg",
        "GgGGGGGGGGgG",
        "g.GGGGGGGGg.",
        "..GGGGGGGgg.",
        "...gGGGGgg..",
        "....gGGgg...",
        ".....gGg....",
        "......g.....",
    ])
    static let ashWraith2 = ol([
        "....hGGg....",
        "...hGGGGg...",
        "..hGmmmmGg..",
        "..GmemmemGg.",
        "..GmmmmmmGg.",
        ".hGGmmmmGGg.",
        "hGGGGGGGGGgg",
        "GgGGGGGGGGgG",
        "g.GGGGGGGGg.",
        "..gGGGGGGGg.",
        "...ggGGGGg..",
        "....ggGGg...",
        "....gGg.....",
        ".....g......",
    ])

    // MARK: Brazier Spirit (empowers allies)
    static let brazierPal: [Character: UInt32] = ["k": 0x1a0806, "a": 0xff6a2a, "A": 0xffd23a, "l": 0xfff2a8, "f": 0x8a1a10,
                                                  "B": 0xc8902a, "h": 0xf2c94c, "b": 0x8a5a1a, "g": 0x5a3a1a]
    static let brazier = ol([
        "...a..a.....",
        "..aAa.aA.a..",
        "..aAAaAAaAa.",
        ".aAfAAAAfAa.",
        ".aAAllllAAa.",
        "..aAAffAAa..",
        "hBBBBBBBBBBb",
        ".hBBgBBgBBb.",
        "..bBBBBBBb..",
        "...bbBBbb...",
        "....bBBb....",
        "...hBBBBb...",
    ])
    static let brazier2 = ol([
        ".....a..a...",
        ".a.aA.aAa...",
        ".aAaAAaAAa..",
        ".aAfAAAAfAa.",
        ".aAAllllAAa.",
        "..aAAffAAa..",
        "hBBBBBBBBBBb",
        ".hBBgBBgBBb.",
        "..bBBBBBBb..",
        "...bbBBbb...",
        "....bBBb....",
        "...hBBBBb...",
    ])

    // MARK: Mortar Golem (lobber)
    static let mortarGolemPal: [Character: UInt32] = ["k": 0x0a0a0e, "S": 0x6a5a5a, "h": 0x9a8a84, "s": 0x3a2e30, "e": 0xffd23a,
                                                      "a": 0xff6a2a, "A": 0xffd23a, "M": 0x4a4a58, "m": 0x2a2a34, "d": 0x1a1418, "H": 0x7a7a8a]
    static let mortarGolem = ol([
        ".........HMMm.",
        ".........MddM.",
        ".........HMMm.",
        "...hSSSs.HMm..",
        "..hSSSSSs.Mm..",
        "..SeSSeSs.Mm..",
        ".hSSSSSSSSMMs.",
        "hSSSaaaaSSSSSs",
        "hSSSaAAaSSSSss",
        "hSSSaaaaSSSSss",
        ".sSSSSSSSSSss.",
        "..sSSs..sSSs..",
        "..ssss..ssss..",
    ])
}
