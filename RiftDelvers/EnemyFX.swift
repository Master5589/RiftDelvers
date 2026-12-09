import SpriteKit

// Enemy-owned world effects: mines, lobbed shells, burning puddles, sweeping beams and curving shots.
// GameScene cannot gain stored properties from an extension, so the state lives in a store bound to the current scene.

final class EnemyFX {
    static var current = EnemyFX()
    weak var scene: GameScene?
    var mines: [Mine] = []
    var lobs: [Lob] = []
    var puddles: [Puddle] = []
    var beams: [Beam] = []
    var curves: [CurveShot] = []
    var shardHazards: [ObjectIdentifier: (count: Int, color: UInt32)] = [:]
    var warped = false
    var forcePhase2 = false

    func clearAll() {
        for m in mines { m.node.removeFromParent() }
        for l in lobs { l.node.removeFromParent() }
        for p in puddles { p.node.removeFromParent() }
        for b in beams { b.node.removeFromParent() }
        mines.removeAll(); lobs.removeAll(); puddles.removeAll(); beams.removeAll(); curves.removeAll(); shardHazards.removeAll()
    }
}

final class Mine {
    let node: SKSpriteNode
    let pos: CGPoint
    let color: UInt32
    var arm: TimeInterval = 0.9
    var fuse: TimeInterval = -1
    var life: TimeInterval = 11
    var friendlyBlast = false
    var dead = false
    var clock: TimeInterval = 0
    weak var owner: Enemy?
    let onTex: SKTexture
    let offTex: SKTexture

    init(at p: CGPoint, color: UInt32) {
        pos = p
        self.color = color
        let rows = ["..k.k..", ".kMMMk.", "kMhMMMk", ".MMLMMk", "kMMMmMk", ".kMmmk.", "..k.k.."]
        onTex = PixelArt.texture("mine_on_\(color)", rows, ["k": EnemyArt.ink, "M": 0x4a4658, "h": 0x8a86a0, "m": 0x2a2834, "L": color])
        offTex = PixelArt.texture("mine_off", rows, ["k": EnemyArt.ink, "M": 0x4a4658, "h": 0x8a86a0, "m": 0x2a2834, "L": 0x1a1820])
        node = pixelSprite(offTex, scale: 1.2)
        node.position = p
        node.zPosition = 6
        node.alpha = 0.6
    }
}

final class Lob {
    let node: SKSpriteNode
    let from: CGPoint
    let to: CGPoint
    let duration: TimeInterval
    let height: CGFloat
    var t: TimeInterval = 0
    let puddle: UInt32?
    var dead = false

    init(from: CGPoint, to: CGPoint, duration: TimeInterval, color: UInt32, puddle: UInt32?) {
        self.from = from
        self.to = to
        self.duration = duration
        self.puddle = puddle
        height = min(150, 60 + from.dist(to) * 0.35)
        node = pixelSprite(PixelArt.bullet(radius: 4, color: color, outline: 0x1a0808))
        node.position = from
        node.zPosition = 230
    }
}

final class Puddle {
    let node: SKSpriteNode
    let pos: CGPoint
    let radius: CGFloat
    var arm: TimeInterval = 0.35
    var life: TimeInterval
    var dead = false

    init(at p: CGPoint, radius: CGFloat, life: TimeInterval, color: UInt32) {
        pos = p
        self.radius = radius
        self.life = life
        let r = Int(radius / K.px)
        node = pixelSprite(PixelArt.disc(radius: r, color: color, alpha: 0.5))
        let rim = pixelSprite(PixelArt.ring(radius: r, thickness: 1, color: lighten(color, 0.35), alpha: 0.8))
        node.addChild(rim)
        let core = pixelSprite(PixelArt.disc(radius: max(1, r / 2), color: lighten(color, 0.45), alpha: 0.45))
        node.addChild(core)
        node.position = p
        node.zPosition = 4
        node.yScale = 0.7
        node.alpha = 0.0
        node.blendMode = .alpha
    }
}

final class Beam {
    weak var owner: Enemy?
    let ownerless: Bool
    var origin: CGPoint
    var angle: CGFloat
    var spin: CGFloat
    var warn: TimeInterval
    let warnTotal: TimeInterval
    var fire: TimeInterval
    let width: CGFloat
    let color: UInt32
    let damage: Int
    let showEnd: Bool
    var dead = false
    let node = SKNode()
    let warnLine: SKSpriteNode
    let endLine: SKSpriteNode
    let beam: SKSpriteNode
    let core: SKSpriteNode
    let glow: SKSpriteNode
    var length: CGFloat = 0
    var sparkClock: TimeInterval = 0

    init(owner: Enemy?, origin: CGPoint, angle: CGFloat, spin: CGFloat, warn: TimeInterval, fire: TimeInterval,
         width: CGFloat, color: UInt32, damage: Int = 1) {
        self.owner = owner
        ownerless = owner == nil
        self.origin = origin
        self.angle = angle
        self.spin = spin
        self.warn = warn
        warnTotal = warn
        self.fire = fire
        self.width = width
        self.color = color
        self.damage = damage
        showEnd = abs(spin) > 0.01
        warnLine = SKSpriteNode(color: UIColor(hex: color, alpha: 0.75), size: CGSize(width: 10, height: 2))
        warnLine.anchorPoint = CGPoint(x: 0, y: 0.5)
        endLine = SKSpriteNode(color: UIColor(hex: color, alpha: 0.3), size: CGSize(width: 10, height: 2))
        endLine.anchorPoint = CGPoint(x: 0, y: 0.5)
        endLine.isHidden = !showEnd
        beam = SKSpriteNode(color: UIColor(hex: color), size: CGSize(width: 10, height: width))
        beam.anchorPoint = CGPoint(x: 0, y: 0.5)
        beam.isHidden = true
        core = SKSpriteNode(color: .white, size: CGSize(width: 10, height: max(2, width * 0.35)))
        core.anchorPoint = CGPoint(x: 0, y: 0.5)
        beam.addChild(core)
        glow = SKSpriteNode(color: UIColor(hex: color, alpha: 0.35), size: CGSize(width: 10, height: width * 2.2))
        glow.anchorPoint = CGPoint(x: 0, y: 0.5)
        glow.blendMode = .add
        glow.zPosition = -1
        beam.addChild(glow)
        node.addChild(warnLine)
        node.addChild(endLine)
        node.addChild(beam)
        node.zPosition = 207
        node.position = origin
    }

    /// Angle where the sweep will end (shown faintly during the warning).
    var endAngle: CGFloat { angle + spin * CGFloat(fire) }
}

final class CurveShot {
    let shot: Projectile
    let turn: CGFloat
    var time: TimeInterval
    init(_ shot: Projectile, turn: CGFloat, time: TimeInterval) { self.shot = shot; self.turn = turn; self.time = time }
}

extension GameScene {
    var fx: EnemyFX {
        if EnemyFX.current.scene !== self {
            EnemyFX.current = EnemyFX()
            EnemyFX.current.scene = self
        }
        return EnemyFX.current
    }

    // MARK: Spawners

    func dropMine(at p: CGPoint, color: UInt32, owner: Enemy?) {
        let m = Mine(at: p, color: color)
        m.owner = owner
        world.addChild(m.node)
        fx.mines.append(m)
    }

    /// Lobs a shell that lands on `to` after `duration`; the landing spot is telegraphed by a hazard circle.
    func lob(from: CGPoint, to: CGPoint, duration: TimeInterval = 1.0, radius: CGFloat = 34, damage: Int = 1,
             color: UInt32, puddle: UInt32? = nil) {
        var dest = to
        if level.solidAt(dest) { dest = from + (to - from) * 0.5 }
        let l = Lob(from: from, to: dest, duration: duration, color: color, puddle: puddle)
        world.addChild(l.node)
        fx.lobs.append(l)
        spawnHazard(at: dest, radius: radius, delay: duration, damage: damage, color: color)
    }

    func spawnPuddle(at p: CGPoint, radius: CGFloat = 18, life: TimeInterval = 3, color: UInt32) {
        guard !level.solidAt(p) else { return }
        let pd = Puddle(at: p, radius: radius, life: life, color: color)
        world.addChild(pd.node)
        fx.puddles.append(pd)
    }

    @discardableResult
    func spawnBeam(owner: Enemy?, from: CGPoint, angle: CGFloat, spin: CGFloat, warn: TimeInterval, fire: TimeInterval,
                   width: CGFloat = 12, color: UInt32, damage: Int = 1) -> Beam {
        let b = Beam(owner: owner, origin: from, angle: angle, spin: spin, warn: warn, fire: fire, width: width, color: color, damage: damage)
        world.addChild(b.node)
        fx.beams.append(b)
        return b
    }

    func curveShot(_ from: CGPoint, _ angle: CGFloat, speed: CGFloat, turn: CGFloat, color: UInt32, time: TimeInterval = 2.2, size: Int = 3) {
        let b = enemyBullet(from, angle, speed: speed, color: color, size: size)
        fx.curves.append(CurveShot(b, turn: turn, time: time))
    }

    /// Hazard that also bursts into a small ring of shards when it detonates.
    func spawnShardHazard(at p: CGPoint, radius: CGFloat, delay: TimeInterval, shards: Int, color: UInt32) {
        spawnHazard(at: p, radius: radius, delay: delay, damage: 1, color: color)
        if let h = hazards.last { fx.shardHazards[ObjectIdentifier(h)] = (shards, color) }
    }

    /// Distance from the origin to the first wall along an angle.
    func rayLength(from p: CGPoint, angle: CGFloat, max: CGFloat = 680) -> CGFloat {
        let d = CGPoint.polar(angle)
        var len: CGFloat = 0
        while len < max {
            if level.solidAt(p + d * (len + 6)) { break }
            len += 6
        }
        return len
    }

    /// A pulsing ring used to telegraph summons / landings (cosmetic only).
    func telegraphRing(at p: CGPoint, radius: Int = 12, color: UInt32, duration: TimeInterval) {
        let r = pixelSprite(PixelArt.ring(radius: radius, thickness: 1, color: color))
        r.position = p
        r.zPosition = 5
        r.yScale = 0.55
        r.alpha = 0.2
        r.run(.sequence([.group([.fadeAlpha(to: 0.95, duration: duration * 0.8),
                                 .repeat(.sequence([.scaleX(to: 1.15, duration: 0.15), .scaleX(to: 0.9, duration: 0.15)]), count: max(1, Int(duration / 0.3)))]),
                         .fadeOut(withDuration: 0.15), .removeFromParent()]))
        world.addChild(r)
    }

    /// An expanding ring pulse (cosmetic).
    func pulse(at p: CGPoint, color: UInt32, scale: CGFloat = 3, duration: TimeInterval = 0.35) {
        let r = pixelSprite(PixelArt.ring(radius: 16, thickness: 2, color: color))
        r.position = p
        r.zPosition = 6
        r.setScale(0.3)
        r.run(.sequence([.group([.scale(to: scale, duration: duration), .fadeOut(withDuration: duration)]), .removeFromParent()]))
        world.addChild(r)
    }

    // MARK: Update

    func updateEnemyFX(_ rawDT: TimeInterval) {
        let dt = rawDT * Double(enemyTimeScale)
        let store = fx
        // Everything hostile disappears once the room is quiet.
        if !enemies.contains(where: { !$0.dead }) && (!store.mines.isEmpty || !store.puddles.isEmpty || !store.beams.isEmpty || !store.lobs.isEmpty) {
            for m in store.mines { m.node.run(.sequence([.fadeOut(withDuration: 0.25), .removeFromParent()])) }
            for p in store.puddles { p.node.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()])) }
            for b in store.beams { b.node.removeFromParent() }
            for l in store.lobs { l.node.removeFromParent() }
            store.mines.removeAll(); store.puddles.removeAll(); store.beams.removeAll(); store.lobs.removeAll(); store.curves.removeAll()
            return
        }
        let p = player!

        // Mines
        for m in store.mines where !m.dead {
            m.clock += dt
            if m.arm > 0 {
                m.arm -= dt
                if m.arm <= 0 { m.node.alpha = 1; m.node.texture = m.onTex }
                continue
            }
            m.life -= dt
            if m.fuse < 0 {
                m.node.texture = Int(m.clock * 2.5) % 2 == 0 ? m.onTex : m.offTex
                if (!gameOver && p.pos.dist(m.pos) < 40) || m.life <= 0 {
                    m.fuse = 0.5
                    Audio.shared.play(.select, volume: 0.4)
                }
                for b in projectiles where b.friendly && !b.dead && b.pos.dist(m.pos) < 12 {
                    b.dead = true
                    m.fuse = 0.12
                    m.friendlyBlast = true
                }
            } else {
                m.fuse -= dt
                m.node.texture = Int(m.fuse * 18) % 2 == 0 ? m.onTex : m.offTex
                if m.fuse <= 0 {
                    m.dead = true
                    m.node.removeFromParent()
                    explode(at: m.pos, radius: 46, damage: m.friendlyBlast ? scaledDamage(4) : 1, friendly: m.friendlyBlast, color: m.color)
                }
            }
        }
        store.mines.removeAll { $0.dead }

        // Lobbed shells
        for l in store.lobs where !l.dead {
            l.t += dt
            let u = CGFloat(min(1, l.t / l.duration))
            let ground = l.from + (l.to - l.from) * u
            l.node.position = ground + CGPoint(x: 0, y: l.height * 4 * u * (1 - u))
            l.node.setScale(1 + 0.35 * 4 * u * (1 - u))
            l.node.zRotation += CGFloat(dt) * 8
            if u >= 1 {
                l.dead = true
                l.node.removeFromParent()
                if let c = l.puddle { spawnPuddle(at: l.to, radius: 22, life: 3.2, color: c) }
            }
        }
        store.lobs.removeAll { $0.dead }

        // Puddles
        for pd in store.puddles where !pd.dead {
            pd.life -= dt
            if pd.arm > 0 {
                pd.arm -= dt
                pd.node.alpha = CGFloat(max(0, 1 - pd.arm / 0.35))
            } else if pd.life < 0.5 {
                pd.node.alpha = CGFloat(max(0, pd.life / 0.5))
            } else {
                pd.node.alpha = 1
                if !gameOver {
                    let d = p.pos - pd.pos
                    if (d.x * d.x) / (pd.radius * pd.radius) + (d.y * d.y) / (pd.radius * pd.radius * 0.5) < 0.8 { hurtPlayer(1) }
                }
            }
            if pd.life <= 0 { pd.dead = true; pd.node.removeFromParent() }
        }
        store.puddles.removeAll { $0.dead }

        // Beams
        for b in store.beams where !b.dead {
            if !b.ownerless {
                guard let o = b.owner, !o.dead else { b.dead = true; b.node.removeFromParent(); continue }
                b.origin = o.pos + CGPoint(x: 0, y: o.isBoss ? 4 : 6)
            }
            b.node.position = b.origin
            if b.warn > 0 {
                b.warn -= dt
                let len = rayLength(from: b.origin, angle: b.angle)
                b.warnLine.size = CGSize(width: len, height: 2)
                b.warnLine.zRotation = b.angle
                b.warnLine.alpha = CGFloat(0.35 + 0.65 * (1 - b.warn / b.warnTotal)) * (Int(b.warn * 14) % 2 == 0 ? 1 : 0.55)
                if b.showEnd {
                    b.endLine.size = CGSize(width: rayLength(from: b.origin, angle: b.endAngle), height: 2)
                    b.endLine.zRotation = b.endAngle
                }
                if b.warn <= 0 {
                    b.warnLine.isHidden = true
                    b.endLine.isHidden = true
                    b.beam.isHidden = false
                    Audio.shared.play(.laser, volume: 0.5)
                }
                continue
            }
            b.fire -= dt
            b.angle += b.spin * CGFloat(dt)
            b.length = rayLength(from: b.origin, angle: b.angle)
            b.beam.size = CGSize(width: b.length, height: b.width * (0.85 + 0.15 * CGFloat(sin(b.fire * 40))))
            b.core.size = CGSize(width: b.length, height: max(2, b.width * 0.35))
            b.glow.size = CGSize(width: b.length, height: b.width * 2.2)
            b.beam.zRotation = b.angle
            b.sparkClock -= dt
            let tip = b.origin + CGPoint.polar(b.angle, b.length)
            if b.sparkClock <= 0 {
                b.sparkClock = 0.06
                burst(at: tip, color: UIColor(hex: b.color), count: 2, speed: 70, size: 3, life: 0.25)
            }
            if !gameOver {
                let rel = p.pos - b.origin
                let dir = CGPoint.polar(b.angle)
                let along = rel.x * dir.x + rel.y * dir.y
                if along > 0 && along < b.length {
                    let perp = abs(rel.x * dir.y - rel.y * dir.x)
                    if perp < b.width * 0.5 + p.radius * 0.6 { hurtPlayer(b.damage) }
                }
            }
            if b.fire <= 0 {
                b.dead = true
                b.node.run(.sequence([.fadeOut(withDuration: 0.12), .removeFromParent()]))
            }
        }
        store.beams.removeAll { $0.dead }

        // Curving shots
        for c in store.curves {
            c.time -= dt
            if c.shot.dead { continue }
            let a = c.shot.vel.angle + c.turn * CGFloat(dt)
            c.shot.vel = .polar(a, c.shot.vel.length)
        }
        store.curves.removeAll { $0.time <= 0 || $0.shot.dead }
    }
}
