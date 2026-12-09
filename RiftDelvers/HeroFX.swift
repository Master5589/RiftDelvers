import SpriteKit

// MARK: - Hero skill effect textures (drawn per art pixel, shown at K.px)

enum HeroFX {
    /// Tinker sentry turret (14x12), faces right.
    static var turretTexture: SKTexture {
        PixelArt.texture("hero_turret", Sprites.heroTurret,
                         ["k": 0x0d0b14, "S": 0x6a7a8c, "W": 0x9aaabb, "t": 0x46525e, "O": 0xe3823a, "o": 0xa85420,
                          "g": 0x7ef0ff, "G": 0x2a8ab8, "M": 0x9a9aaa, "m": 0x4a4a58])
    }

    static let aegisFrames = 6

    /// Aegis barrier rim with six rune ticks. The runes advance 10 degrees per frame, so cycling
    /// the frames spins them while every pixel stays on the art grid (no rotated-sprite jaggies).
    static func aegisRing(frame: Int) -> SKTexture {
        let r = 22
        let d = r * 2 + 1
        let spin = Double(frame % aegisFrames) * 60 / Double(aegisFrames)
        return PixelArt.custom("hfx_aegis_ring\(frame % aegisFrames)", size: CGSize(width: d, height: d)) { c in
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    var col: UIColor?
                    if dist <= Double(r) + 0.35 && dist > Double(r) - 0.75 {
                        col = UIColor(hex: 0xfff0a0)
                    } else if dist <= Double(r) - 0.75 && dist > Double(r) - 1.8 {
                        col = UIColor(hex: 0xe0a830, alpha: 0.85)
                    } else if dist <= Double(r) - 3.2 && dist > Double(r) - 5.6 {
                        // six short radial rune ticks
                        var a = atan2(dy, dx) * 180 / .pi - spin
                        while a < 0 { a += 360 }
                        let off = a.truncatingRemainder(dividingBy: 60)
                        if off < 4.5 || off > 55.5 { col = UIColor(hex: 0xffe27a, alpha: 0.9) }
                    }
                    if let col { c.setFillColor(col.cgColor); c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    /// Non-rotating sheen of the Aegis barrier: faint gold fill and a top-left highlight arc.
    static var aegisShine: SKTexture {
        let r = 22
        let d = r * 2 + 1
        return PixelArt.custom("hfx_aegis_shine", size: CGSize(width: d, height: d)) { c in
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    guard dist <= Double(r) - 1.8 else { continue }
                    // image y grows downward, so the top-left is dx < 0, dy < 0
                    let a = atan2(-dy, dx) * 180 / .pi
                    var col = UIColor(hex: 0xf2c94c, alpha: 0.09)
                    if dist > Double(r) - 4.2 && a > 105 && a < 165 { col = UIColor(white: 1, alpha: 0.75) }
                    else if dist > Double(r) - 4.2 && a > 95 && a < 175 { col = UIColor(white: 1, alpha: 0.35) }
                    else if dist > Double(r) - 3.2 && a < -20 && a > -70 { col = UIColor(hex: 0xe0a830, alpha: 0.3) }
                    c.setFillColor(col.cgColor)
                    c.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            // sparkle
            c.setFillColor(UIColor.white.cgColor)
            for (x, y) in [(11, 9), (10, 10), (11, 10), (12, 10), (11, 11)] { c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
        }
    }

    /// Shock-wave band sets, listed from the outer edge inwards (width in art pixels, colour, alpha).
    typealias RingBand = (width: Int, color: UInt32, alpha: CGFloat)
    /// Flame Nova: dark-red rim, orange, hot yellow core, orange.
    static let novaBands: [RingBand] = [(1, 0xb8282a, 1), (1, 0xff7a2a, 1), (1, 0xffe066, 1), (1, 0xff9a2a, 0.85)]
    static let aegisBands: [RingBand] = [(1, 0xfff0a0, 1), (1, 0xe0a830, 0.8)]
    static let frenzyBands: [RingBand] = [(1, 0xff8a6a, 1), (1, 0xe0303a, 1), (1, 0x8a1424, 0.7)]
    static let chronoBands: [RingBand] = [(1, 0xd8fbff, 1), (1, 0x5ae0ff, 0.8), (2, 0x2aa8c8, 0.35)]

    /// A ring of the given radius (art pixels) drawn from `bands`, every pixel on the art grid.
    /// Filled row by row as spans, so even screen-sized waves build quickly.
    static func ringTexture(_ key: String, radius r: Int, bands: [RingBand]) -> SKTexture {
        let d = r * 2 + 1
        return PixelArt.custom("hfx_\(key)_r\(r)_b\(bands.count)", size: CGSize(width: d, height: d)) { c in
            var outer = Double(r) + 0.4
            for band in bands {
                let inner = outer - Double(band.width)
                c.setFillColor(UIColor(hex: band.color, alpha: band.alpha).cgColor)
                for y in 0...(2 * r) {
                    let dy = Double(y - r)
                    let o2 = outer * outer - dy * dy
                    guard o2 >= 0 else { continue }
                    let hi = Int(o2.squareRoot())
                    let i2 = inner * inner - dy * dy
                    let lo = i2 >= 0 ? Int(i2.squareRoot()) + 1 : 0
                    guard hi >= lo else { continue }
                    if lo == 0 {
                        c.fill(CGRect(x: r - hi, y: y, width: hi * 2 + 1, height: 1))
                    } else {
                        c.fill(CGRect(x: r + lo, y: y, width: hi - lo + 1, height: 1))
                        c.fill(CGRect(x: r - hi, y: y, width: hi - lo + 1, height: 1))
                    }
                }
                outer = inner
            }
        }
    }

    /// Frames of an expanding ring that eases out from `r0` to `r1` art pixels. Inner bands
    /// drop away as it grows, so the wave thins out instead of being scaled up into blocks.
    static func waveFrames(_ key: String, from r0: Int, to r1: Int, count n: Int, bands: [RingBand]) -> [SKTexture] {
        (0..<n).map { i in
            let t = Double(i) / Double(max(1, n - 1))
            let r = r0 + Int((Double(r1 - r0) * (1 - (1 - t) * (1 - t))).rounded())
            let keep = max(1, bands.count - i * bands.count / n)
            return ringTexture(key, radius: r, bands: Array(bands.prefix(keep)))
        }
    }

    /// Chrono Field clock face laid on the ground: rim plus twelve hour ticks.
    static var chronoFace: SKTexture {
        let r = 26
        let d = r * 2 + 1
        return PixelArt.custom("hfx_chrono_face", size: CGSize(width: d, height: d)) { c in
            for y in 0..<d {
                for x in 0..<d {
                    let dx = Double(x - r), dy = Double(y - r)
                    let dist = (dx * dx + dy * dy).squareRoot()
                    var a = atan2(dy, dx) * 180 / .pi
                    if a < 0 { a += 360 }
                    let off = a.truncatingRemainder(dividingBy: 30)
                    let major = a.truncatingRemainder(dividingBy: 90)
                    var col: UIColor?
                    if dist <= Double(r) + 0.3 && dist > Double(r) - 1 { col = UIColor(hex: 0x9af6ff) }
                    else if dist <= Double(r) - 2.5 && dist > Double(r) - 3.4 { col = UIColor(hex: 0x5ae0ff, alpha: 0.55) }
                    else if dist <= Double(r) - 4 && dist > Double(r) - (major < 4 || major > 86 ? 8.5 : 6.5) && (off < 3.5 || off > 26.5) {
                        col = UIColor(hex: 0xd8fbff)
                    } else if dist <= 2.2 { col = UIColor(hex: 0xd8fbff) }
                    if let col { c.setFillColor(col.cgColor); c.fill(CGRect(x: x, y: y, width: 1, height: 1)) }
                }
            }
        }
    }

    /// Clock hand pointing along +x from the left edge (anchor it at x = 0).
    static var chronoHand: SKTexture {
        PixelArt.texture("hfx_chrono_hand", ["hhhhhhhhhhhhhhhhHH", "hhhhhhhhhhhhhhhhhH"], ["h": 0x9af6ff, "H": 0xffffff])
    }
}

// MARK: - Scene-side hero effects

extension GameScene {
    /// Hero visuals that must keep running after the run ends (the fallen pose, the chrono dial).
    /// Driven from updateSentries, which the scene calls every frame.
    func updateHeroFX(_ dt: TimeInterval) {
        guard let p = player else { return }
        if gameOver && state.hp <= 0 && !p.fallen {
            p.fall()
            for _ in 0..<6 { heroDust(at: p.pos + CGPoint(x: rnd(-16, 16), y: rnd(-12, -6)), delay: 0.14) }
        }
        p.updateChronoDial(dt, active: chrono > 0 && !p.fallen)
    }

    func heroDust(at pt: CGPoint, delay: TimeInterval = 0, color: UInt32 = 0xd8d0e0) {
        let puff = pixelSprite(PixelArt.disc(radius: 3, color: color, alpha: 0.6))
        puff.position = pt
        puff.zPosition = 5
        puff.setScale(0.6)
        puff.alpha = 0
        puff.run(.sequence([.wait(forDuration: delay), .fadeAlpha(to: 1, duration: 0),
                            .group([.scale(to: 1.8, duration: 0.4), .fadeOut(withDuration: 0.4),
                                    .moveBy(x: rnd(-8, 8), y: rnd(4, 10), duration: 0.4)]),
                            .removeFromParent()]))
        world.addChild(puff)
    }

    /// Expanding pixel ring used by several skills: it swaps between textures drawn at each
    /// radius (kept at K.px per art pixel) and fades over the second half of its life.
    func heroShockRing(_ key: String, bands: [HeroFX.RingBand], at pt: CGPoint, toRadius radius: CGFloat,
                       duration: TimeInterval, delay: TimeInterval = 0, additive: Bool = false) {
        let r1 = max(4, Int(radius / K.px))
        let n = max(6, min(14, Int(duration * 30)))
        let frames = HeroFX.waveFrames(key, from: max(3, r1 / 8), to: r1, count: n, bands: bands)
        let ring = SKSpriteNode(texture: frames[0])
        ring.size = frames[0].size()
        ring.setScale(K.px)
        ring.position = pt
        ring.zPosition = 239
        if additive { ring.blendMode = .add }
        ring.alpha = 0
        ring.run(.sequence([.wait(forDuration: delay), .fadeAlpha(to: 1, duration: 0),
                            .group([.animate(with: frames, timePerFrame: duration / Double(n), resize: true, restore: false),
                                    .sequence([.wait(forDuration: duration * 0.45), .fadeOut(withDuration: duration * 0.55)])]),
                            .removeFromParent()]))
        world.addChild(ring)
    }

    func heroGlowFlash(at pt: CGPoint, color: UInt32, size: CGFloat, duration: TimeInterval) {
        let g = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: size, height: size))
        g.color = UIColor(hex: color)
        g.colorBlendFactor = 1
        g.blendMode = .add
        g.position = pt
        g.zPosition = 238
        g.alpha = 0.8
        g.run(.sequence([.group([.scale(to: 1.3, duration: duration), .fadeOut(withDuration: duration)]), .removeFromParent()]))
        world.addChild(g)
    }

    /// Square pixel sparks flying outward (sizes snap to the art grid).
    func heroSparks(at pt: CGPoint, colors: [UInt32], count: Int, speed: CGFloat, life: TimeInterval, rise: CGFloat = 0) {
        for i in 0..<count {
            let px = K.px * (i % 3 == 0 ? 2 : 1)
            let s = SKSpriteNode(color: UIColor(hex: colors[i % colors.count]), size: CGSize(width: px, height: px))
            s.position = pt
            s.zPosition = 251
            let a = CGFloat(i) / CGFloat(count) * .pi * 2 + rnd(-0.2, 0.2)
            let v = speed * rnd(0.6, 1) * CGFloat(life)
            let mv = SKAction.moveBy(x: cos(a) * v, y: sin(a) * v + rise, duration: life)
            mv.timingMode = .easeOut
            s.run(.sequence([.group([mv, .sequence([.wait(forDuration: life * 0.5), .fadeOut(withDuration: life * 0.5)])]),
                             .removeFromParent()]))
            world.addChild(s)
        }
    }

    func sentryMuzzleFlash(_ s: Sentry, angle: CGFloat) {
        let f = pixelSprite(PixelArt.star(0x7ef0ff))
        f.position = s.pos + CGPoint(x: cos(angle) * 14, y: 6 + sin(angle) * 10)
        f.zPosition = s.node.zPosition + 0.01
        f.blendMode = .add
        f.run(.sequence([.wait(forDuration: 0.05), .removeFromParent()]))
        world.addChild(f)
        s.node.removeAction(forKey: "kick")
        s.node.position = s.pos
        s.node.run(.sequence([.moveBy(x: -cos(angle) * 2, y: 0, duration: 0.03), .move(to: s.pos, duration: 0.07)]), withKey: "kick")
    }
}
