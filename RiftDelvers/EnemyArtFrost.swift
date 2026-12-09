import Foundation

// Frost Hollow bestiary art (original designs).
extension EnemyArt {
    // MARK: Shard Slime
    static let shardSlimePal: [Character: UInt32] = ["k": ink, "B": 0x6ac4ec, "h": 0xd0f6ff, "b": 0x3a86bc, "d": 0x285c94,
                                                     "c": 0xffffff, "C": 0xa8e8ff, "e": 0xffffff, "p": 0x10203a, "m": 0x1a3a6a]
    static let shardSlime = ol([
        "..c...C..c..",
        "..Cc.cCc.Cc.",
        "..hCcCBCcCb.",
        ".hhBBBBBBBb.",
        "hhBBBBBBBBbb",
        "hBBBBBBBBBbb",
        "BBppBBBBppbb",
        "BBepBBBBepbb",
        "BBppBBBBppbb",
        "bBBBBmmBBbbb",
        "bbBBBBBBbbbd",
        ".bbbbbbbbdd.",
    ])
    static let shardSlime2 = ol([
        "............",
        "..c...C..c..",
        "..Cc.cCc.Cc.",
        ".hhCcCBCcCb.",
        "hhBBBBBBBBbb",
        "hBBBBBBBBBbb",
        "BBppBBBBppbb",
        "BBepBBBBepbb",
        "BBppBBBBppbb",
        "bBBBBmmBBbbb",
        "bbBBBBBBbbbd",
        "bbbbbbbbbddd",
    ])

    // MARK: Snow Goblin (fur hood)
    static let snowGoblinPal: [Character: UInt32] = ["k": ink, "F": 0xe8f0f8, "f": 0xa8b8cc, "h": 0xffffff, "B": 0x6aa8a8, "b": 0x3e7474,
                                                     "e": 0xffe066, "p": ink, "m": 0x2a1a2a, "w": 0xf4f8ff, "c": 0x3a5fb0, "C": 0x6a8ae0,
                                                     "d": 0x2a2a40, "a": 0xf2c94c]
    static let snowGoblin = ol([
        "....hFFFFf....",
        "..hFFFFFFFFf..",
        ".hFFFFFFFFFFf.",
        ".FFfBBBBBBfFf.",
        "hFfBepBBepBfFf",
        "FFfBppBBppBfFf",
        "FFfbBwmmwBbfFf",
        ".FffbbbbbbffF.",
        "..cCCccccccc..",
        ".FcCccccccccF.",
        ".fcCcccaaccdf.",
        "..cccccccccd..",
        "...dd....dd...",
    ])
    static let snowGoblin2 = ol([
        "....hFFFFf....",
        "..hFFFFFFFFf..",
        ".hFFFFFFFFFFf.",
        ".FFfBBBBBBfFf.",
        "hFfBepBBepBfFf",
        "FFfBppBBppBfFf",
        "FFfbBwmmwBbfFf",
        ".FffbbbbbbffF.",
        "..cCCccccccc..",
        ".FcCccccccccF.",
        ".fcCcccaaccdf.",
        "..cccccccccd..",
        "..dd......dd..",
    ])

    // MARK: Ice Wisp (flyer)
    static let iceWispPal: [Character: UInt32] = ["k": 0x10203a, "B": 0xc8f4ff, "h": 0xffffff, "b": 0x7ac8e8, "C": 0xa8e8ff,
                                                  "c": 0x5ab0d8, "p": 0x1a3a8a]
    static let iceWisp = ol([
        ".....hc.....",
        ".....hc.....",
        ".....Cc.....",
        "...hBBBBb...",
        "..hBBBBBBb..",
        "hhCBpBBpBbcc",
        "hhCBBBBBBbcc",
        "..bBBBBBBb..",
        "...bBBBBb...",
        ".....Cc.....",
        ".....Cc.....",
        ".....cc.....",
    ])
    static let iceWisp2 = ol([
        "............",
        ".....hc.....",
        ".....Cc.....",
        "...hBBBBb...",
        "..hBBBBBBb..",
        ".hCBpBBpBbc.",
        ".hCBBBBBBbc.",
        "..bBBBBBBb..",
        "...bBBBBb...",
        ".....Cc.....",
        ".....cc.....",
        "............",
    ])

    // MARK: Glacial Pylon (stationary spiral)
    static let glacialPylonPal: [Character: UInt32] = ["k": 0x0e1a2e, "h": 0xe8fbff, "C": 0x8ad8f8, "c": 0x4a90c0, "a": 0x7ef0ff,
                                                       "A": 0xffffff, "S": 0x8a96a8, "s": 0x5a6478, "T": 0xb8c4d4]
    static let glacialPylon = ol([
        ".....hC.....",
        "....hCCc....",
        "..h.hCCc.C..",
        ".hCchCCcCcc.",
        ".hCchCCcCcc.",
        ".hCchaAcCcc.",
        ".hCchAAaCcc.",
        ".hCchaacCcc.",
        ".hCchCCcCcc.",
        "..CchCCcCc..",
        ".TSSSSSSSss.",
        "TSSSSSSSSsss",
        "ssssssssssss",
    ])

    // MARK: Frostback Brute (charger)
    static let frostbackPal: [Character: UInt32] = ["k": 0x0e1a26, "F": 0xe8f0f8, "f": 0xa0b0c8, "h": 0xffffff, "s": 0x5a8ab8,
                                                    "S": 0x3a6290, "e": 0xff4a4a, "w": 0xf8f8ff, "m": 0x2a1a2a, "H": 0xd8c8a0, "W": 0xa89870]
    static let frostback = ol([
        ".H............H.",
        ".HW..hFFFFf..WH.",
        "..HWhFFFFFFfWH..",
        "...hFFFFFFFFf...",
        "..hFFssssssFFf..",
        ".hFFFsessesFFFf.",
        "hFFFFswmmwsFFFFf",
        "hFFFFFssssFFFFff",
        "FFFfFFFFFFFFfFff",
        "FFFfFFFFFFFFfFff",
        "FFFffFFFFFFffFff",
        "sss.ffFFFFff.SSS",
        "....fFFFFFFf....",
        "...SSf....fSS...",
    ])
    static let frostback2 = ol([
        ".H............H.",
        ".HW..hFFFFf..WH.",
        "..HWhFFFFFFfWH..",
        "...hFFFFFFFFf...",
        "..hFFssssssFFf..",
        ".hFFFsessesFFFf.",
        "hFFFFswmmwsFFFFf",
        "hFFFFFssssFFFFff",
        "FFFfFFFFFFFFfFff",
        "FFFfFFFFFFFFfFff",
        "FFFffFFFFFFffFff",
        "sss.ffFFFFff.SSS",
        "....fFFFFFFf....",
        "..SSf......fSS..",
    ])

    // MARK: Rime Hound (dasher) - faces right
    static let rimeHoundPal: [Character: UInt32] = ["k": 0x0e1a26, "F": 0xa8d8f0, "h": 0xe8fbff, "f": 0x5a90b8, "d": 0x3a6890,
                                                    "e": 0x7ef0ff, "s": 0x2a4a7a, "w": 0xffffff, "c": 0xe8fbff]
    static let rimeHound = ol([
        "..........hF.F..",
        ".........hFFFFF.",
        "F........FFeFFFF",
        "F...c.c.cFFFFFss",
        "FFhFFFFFFFFFFww.",
        ".FFFFFFFFFFFFf..",
        "..fFFFFFFFFFff..",
        "..ff.ff..ff.ff..",
        "..ff.ff..ff.ff..",
        ".dd.dd..dd.dd...",
    ])
    static let rimeHound2 = ol([
        "..........hF.F..",
        ".........hFFFFF.",
        "F........FFeFFFF",
        "F...c.c.cFFFFFss",
        "FFhFFFFFFFFFFww.",
        ".FFFFFFFFFFFFf..",
        "..fFFFFFFFFFff..",
        ".ff..ff..ff..ff.",
        "ff...ff..ff...ff",
        "d....dd..dd....d",
    ])

    // MARK: Rime Sentry (sweeping laser)
    static let rimeSentryPal: [Character: UInt32] = ["k": 0x0e1a26, "S": 0x8aa8c8, "h": 0xd0e8ff, "s": 0x4a6488, "a": 0x2a3a5a,
                                                     "L": 0x7ef0ff, "l": 0x3ac0e0, "p": 0xffffff, "c": 0x3a4a6a, "C": 0x6a80a0]
    static let rimeSentry = ol([
        "...hSSSSs...",
        "..hSSSSSSs..",
        ".hSaaaaaaSs.",
        ".hSaLLLlaSs.",
        "hSSaLpLlaSss",
        "hSSaLLllaSss",
        ".SSaaaaaaSs.",
        ".sSSSSSSSss.",
        "...sSSSSs...",
        "....SSss....",
        "...cSSssc...",
        "..cCSSsscc..",
        ".cCCcccccccc",
    ])

    // MARK: Hoarfrost Seer (teleporter)
    static let hoarfrostSeerPal: [Character: UInt32] = ["k": 0x0a1224, "C": 0x4a6ab0, "h": 0x8ab0e8, "c": 0x2a3a70, "d": 0x1a2448,
                                                        "m": 0x0d1a2a, "w": 0xe8f4ff, "e": 0x7ef0ff, "a": 0xb8e0ff]
    static let hoarfrostSeer = ol([
        ".....hc.....",
        "....hCCc....",
        "....hCCc....",
        "...hCCCCc...",
        "...hCmmCc...",
        "..hCmwwmCc..",
        "..hCweewCc..",
        "..hCmwwmCc..",
        ".hCCCmmCCCc.",
        "hCCdCCCCdCcc",
        "hCdaCCCCadcc",
        ".CCCCCCCCcc.",
        "..CCCCCCcc..",
        "...cCCcc....",
        "....cc.c....",
    ])
    static let hoarfrostSeer2 = ol([
        ".....hc.....",
        "....hCCc....",
        "....hCCc....",
        "...hCCCCc...",
        "...hCmmCc...",
        "..hCmwwmCc..",
        "..hCweewCc..",
        "..hCmwwmCc..",
        ".hCCCmmCCCc.",
        "hCCdCCCCdCcc",
        "hCdaCCCCadcc",
        ".CCCCCCCCcc.",
        "..CCCCCCcc..",
        "...cCCc.c...",
        "...c..cc....",
    ])

    // MARK: Frost Mite (mine layer)
    static let frostMitePal: [Character: UInt32] = ["k": 0x0a1224, "B": 0x3a5a9a, "h": 0x7a9ad8, "b": 0x24386a, "d": 0x1a2440,
                                                    "C": 0xa8e8ff, "c": 0x5ab0d8, "l": 0x1a2440, "e": 0x7ef0ff, "w": 0xe8f4ff]
    static let frostMite = ol([
        ".....hC.....",
        "....hCCc....",
        "..hhBCCcBb..",
        ".hBBBCcBBBb.",
        "lhBBBBBBBBbl",
        ".BBBBBBBBBb.",
        "lbBBBBBBBbbl",
        "..bddddddb..",
        ".l.deddedl..",
        "....w..w....",
    ])
    static let frostMite2 = ol([
        ".....hC.....",
        "....hCCc....",
        "..hhBCCcBb..",
        "lhBBBCcBBBbl",
        ".hBBBBBBBBb.",
        "lBBBBBBBBBbl",
        ".bBBBBBBBbb.",
        "l.bddddddb.l",
        "...deddedl..",
        "....w..w....",
    ])

    // MARK: Hail Totem (orbiter)
    static let hailTotemPal: [Character: UInt32] = ["k": 0x0a1224, "C": 0x9ad8f0, "h": 0xe8fbff, "c": 0x4a90c0, "S": 0x7ab8e0,
                                                    "s": 0x3a7ab0, "e": 0x1a3a8a, "m": 0x2a4a7a, "a": 0x7ef0ff, "d": 0x3a5a7a]
    static let hailTotem = ol([
        ".c..cc..c.",
        ".CccCCccC.",
        "hCCCCCCCCc",
        "hCeeCCeeCc",
        "hCCCCCCCCc",
        "hCCmmmmCCc",
        "cccccccccc",
        ".hSSSSSSs.",
        ".hSeSSeSs.",
        ".hSSmmSSs.",
        ".ssssssss.",
        "hCCCCCCCCc",
        "hCCaaaaCCc",
        "hCCCCCCCCc",
        "cccccccccc",
        ".dd....dd.",
    ])

    // MARK: Frost Jumper (leaper)
    static let frostJumperPal: [Character: UInt32] = ["k": 0x0a1224, "B": 0x6ab0e0, "h": 0xc8f0ff, "b": 0x3a6aa0, "e": 0xff4a6a,
                                                      "l": 0x2a4a7a, "w": 0xe8f4ff]
    static let frostJumper = ol([
        "......hBBb......",
        "....hhBBBBbb....",
        ".l.hBBBBBBBBb.l.",
        "l.lBBeBeeBeBBl.l",
        "l.lBBBBBBBBBbl.l",
        ".l.lbBBBBBBbl.l.",
        "..l.lbbbbbbl.l..",
        ".l..l.w..w.l..l.",
    ])
    static let frostJumper2 = ol([
        "................",
        "......hBBb......",
        "l...hhBBBBbb...l",
        ".l.hBBBBBBBBb.l.",
        "..lBBeBeeBeBBl..",
        ".llBBBBBBBBBbll.",
        "l..lbBBBBBBbl..l",
        "..l..bbbbbb..l..",
    ])

    // MARK: Glacier Golem (shield-bearer)
    static let glacierGolemPal: [Character: UInt32] = ["k": 0x0a1224, "C": 0x8ac8e8, "h": 0xd8f4ff, "c": 0x4a84b0, "d": 0x2e5a84,
                                                       "e": 0x7ef0ff]
    static let glacierGolem = ol([
        ".....hCCc.....",
        "....hddddc....",
        "....dedded....",
        "....cddddc....",
        ".hCCChCCCCcCc.",
        "hCCCChCcCCcCCc",
        "hCCcChCCcCcCCc",
        "hCCcCCcCCCcCcc",
        "CCCccCCCCccCcc",
        "cCC.cCCCCc.Ccc",
        ".cc.cCCCCc.cc.",
        "....cCc.cCc...",
        "....ddd.ddd...",
    ])
    static let glacierGolem2 = ol([
        ".....hCCc.....",
        "....hddddc....",
        "....dedded....",
        "....cddddc....",
        ".hCCChCCCCcCc.",
        "hCCCChCcCCcCCc",
        "hCCcChCCcCcCCc",
        "hCCcCCcCCCcCcc",
        "CCCccCCCCccCcc",
        "cCC.cCCCCc.Ccc",
        ".cc.cCCCCc.cc.",
        "...cCc...cCc..",
        "...ddd...ddd..",
    ])
    static let iceShieldPal: [Character: UInt32] = ["k": 0x0a1224, "S": 0xa8e8ff, "h": 0xffffff, "s": 0x5ab0d8, "r": 0x3a86bc]
    static let iceShield = ol([
        ".hSSs.",
        "hhSSSs",
        "hSSrSs",
        "hSrSSs",
        "hSSSrs",
        "hSSSSs",
        "SSSSss",
        ".ssss.",
    ])

    // MARK: Drift Maw (burrower)
    static let driftMawPal: [Character: UInt32] = ["k": 0x0a1224, "S": 0xd8e8f8, "h": 0xffffff, "s": 0x8aa0c0, "d": 0x5a7090,
                                                   "e": 0xff5a5a, "m": 0x2a1a3a, "w": 0xe8fbff, "t": 0xd86a8a]
    static let driftMaw = ol([
        "....hSSSSs....",
        "..hSSSSSSSSs..",
        ".hSSeSSSSeSSs.",
        "hSSSSSSSSSSSss",
        "SSwmwmwmwmwmSs",
        "SSmmmmmmmmmmSs",
        "SSmmmttttmmmSs",
        "sSwmwmwmwmwmss",
        ".sSSSSSSSSSss.",
        "..ssssssssss..",
    ])
}
