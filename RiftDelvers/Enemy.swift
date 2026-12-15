import SpriteKit

// MARK: - Enemy

final class Enemy {
    let def: EnemyDef
    let boss: BossDef?
    let room: Room
    let node = SKNode()
    let sprite: SKSpriteNode
    let shadow: SKSpriteNode
    let normalTex: SKTexture
    let flashTex: SKTexture
    let frames: [(SKTexture, SKTexture)]
    var pos: CGPoint
    var vel: CGPoint = .zero
    var hp: Int
    let maxHP: Int
    let radius: CGFloat
    let elite: Bool

    var spawnTimer: TimeInterval = 0.9
    /// Seeds this foe's drops (see RunState.enemyDrops); waves set it from the floor's seed.
    var lootRoll = UInt64.random(in: 0...UInt64.max)
    var attackTimer: TimeInterval
    var telegraph: TimeInterval = 0
    var wanderDir: CGPoint = .zero
    var wanderTimer: TimeInterval = 0
    var chargeTime: TimeInterval = 0
    var chargeDelay: TimeInterval = 0
    var moveDir: CGPoint = .zero
    var fuse: TimeInterval = 0
    var burstLeft = 0
    var burstTimer: TimeInterval = 0
    var spiral: CGFloat = 0
    var burn: TimeInterval = 0
    var burnTick: TimeInterval = 0
    var freeze: TimeInterval = 0
    var poison: TimeInterval = 0
    var poisonTick: TimeInterval = 0
    var flash: TimeInterval = 0
    var dead = false
    var sniperAngle: CGFloat = 0
    var sniperLine: SKSpriteNode?
    var flyClock = Double.random(in: 0...6)

    // Behaviour state (see EnemyBehaviors.swift)
    var hidden = false              // burrowed / phased / airborne / dormant: can't be hit or targeted
    var aiState = 0
    var aiTimer: TimeInterval = 0
    var aiTimer2: TimeInterval = 0
    var target: CGPoint = .zero
    var facing: CGFloat = -.pi / 2
    var orbs: [Projectile] = []
    var orbAngle: CGFloat = 0
    var empower: TimeInterval = 0
    var trailClock: TimeInterval = 0
    var dashLeft = 0
    weak var master: Enemy?
    var marker: SKNode?
    var shieldNode: SKSpriteNode?
    var mound: SKSpriteNode?
    var disguiseTex: SKTexture?
    var lift: CGFloat = 0
    var squish: CGFloat = 1
    var jitter: CGFloat = 0
    var origin: CGPoint = .zero
    var animClock = Double.random(in: 0...2)
    var fade: CGFloat = 1
    var shieldDown: TimeInterval = 0   // shield-bearers: >0 while the shield is lowered

    // Boss state
    var move: BossMove?
    var lastMove: BossMove?
    var moveClock: TimeInterval = 0
    var moveStep = 0
    var bossTimer: TimeInterval = 2.2
    var fireAcc: TimeInterval = 0
    var lockedAngle: CGFloat = 0
    var phase2 = false
    var ambient: TimeInterval = 0

    var isBoss: Bool { boss != nil }
    var active: Bool { spawnTimer <= 0 && !dead && !hidden }
    var bulletColor: UInt32 { boss?.bulletColor ?? def.bulletColor }
    private let baseY: CGFloat
    private var floats: Bool { boss?.hover ?? def.floats }
    private var squashes: Bool { !floats && (isBoss || (def.behavior != .stationary && def.behavior != .laser)) }

    init(def: EnemyDef, boss: BossDef? = nil, room: Room, at p: CGPoint, hpScale: Double, elite: Bool) {
        self.def = def
        self.boss = boss
        self.room = room
        self.elite = elite
        pos = p
        let baseHP = Double(boss?.hp ?? def.hp) * hpScale * (elite ? 2.6 : 1)
        hp = max(1, Int(baseHP))
        maxHP = hp
        let scale = (boss?.scale ?? def.scale) * (elite ? 1.3 : 1)
        frames = boss?.frames ?? def.frames
        normalTex = frames[0].0
        flashTex = frames[0].1
        sprite = pixelSprite(normalTex, scale: scale)
        radius = boss != nil ? normalTex.size().width * K.px * scale * 0.36 : def.radius * (elite ? 1.3 : 1) * def.scale
        shadow = pixelSprite(PixelArt.shadow, scale: max(1, sprite.size.width / 28 * 0.95))
        shadow.position = CGPoint(x: 0, y: -sprite.size.height * 0.42)
        shadow.zPosition = -2
        baseY = sprite.size.height * 0.08 + ((boss?.hover ?? def.floats) ? 6 : 0)
        sprite.position = CGPoint(x: 0, y: baseY)
        attackTimer = def.interval * Double.random(in: 0.6...1.2)
        node.addChild(shadow)
        node.addChild(sprite)
        if elite {
            let aura = pixelSprite(PixelArt.ring(radius: 12, thickness: 1, color: 0xffd23a), scale: scale * 0.9)
            aura.alpha = 0.7
            aura.zPosition = -1
            aura.position = shadow.position
            aura.yScale = 0.4
            aura.run(.repeatForever(.sequence([.fadeAlpha(to: 0.25, duration: 0.5), .fadeAlpha(to: 0.8, duration: 0.5)])))
            node.addChild(aura)
        }
        if boss == nil {
            if let st = def.shieldTexture {
                let s = pixelSprite(st, scale: scale)
                s.zPosition = 1
                node.addChild(s)
                shieldNode = s
            }
            if def.behavior == .mimic, let d = def.disguiseTexture {
                disguiseTex = d
                hidden = true
                aiState = 0
            }
        }
        node.position = p
        node.alpha = 0.0
    }

    func updateVisual(facing dx: CGFloat) {
        node.position = pos
        node.zPosition = entityZ(pos.y) + (lift > 4 ? 0.5 : 0)
        if let d = disguiseTex, aiState == 0 {
            sprite.texture = d
            sprite.xScale = 1
            sprite.yScale = 1
            sprite.colorBlendFactor = 0
            sprite.position = CGPoint(x: 0, y: baseY)
            return
        }
        if abs(dx) > 1 { sprite.xScale = dx < 0 ? -1 : 1 }
        let fi = frames.count > 1 ? Int(animClock / max(0.05, boss?.animRate ?? def.animRate)) % frames.count : 0
        let blink = flash > 0 || (telegraph > 0 && Int(telegraph * 24) % 2 == 0) || (fuse > 0 && Int(fuse * 16) % 2 == 0)
        sprite.texture = blink ? frames[fi].1 : frames[fi].0
        let bob: CGFloat = floats ? CGFloat(sin(animClock * 5.5)) * 3 : 0
        sprite.position = CGPoint(x: jitter, y: baseY + bob + lift)
        sprite.yScale = (squashes ? 1 - (isBoss ? 0.03 : 0.05) * CGFloat(0.5 + 0.5 * sin(animClock * (isBoss ? 4 : 10))) : 1) * squish
            * (flash > 0 ? 0.85 : 1)                       // squash for the hit-flash frames
            * (telegraph > 0 && !isBoss ? 1.12 : 1)        // rear up while winding up an attack
        shadow.setScale(lift > 0 ? max(0.45, 1 - lift / 160) : 1)
        if burn > 0 { sprite.color = UIColor(hex: 0xff9a5a); sprite.colorBlendFactor = 0.45 }
        else if freeze > 0 { sprite.color = UIColor(hex: 0x8fe8ff); sprite.colorBlendFactor = 0.55 }
        else if poison > 0 { sprite.color = UIColor(hex: 0x8aff5a); sprite.colorBlendFactor = 0.45 }
        else if empower > 0 { sprite.color = UIColor(hex: 0xff6a2a); sprite.colorBlendFactor = 0.3 + 0.15 * CGFloat(sin(animClock * 12)) }
        else { sprite.colorBlendFactor = 0 }
        if let s = shieldNode {
            let lowered = shieldDown > 0
            let a = facing + (lowered ? (cos(facing) >= 0 ? -1.3 : 1.3) : 0)
            let off = CGPoint.polar(a, radius * (lowered ? 0.75 : 0.85))
            s.position = CGPoint(x: off.x, y: baseY + off.y * 0.55 - (lowered ? 6 : 2))
            s.zPosition = sin(a) > 0.2 ? -0.5 : 1
            s.zRotation = lowered ? (cos(facing) >= 0 ? -0.5 : 0.5) : 0
            s.alpha = lowered ? 0.75 : 1
            s.texture = blink ? flashShield : normalShield
        }
    }

    private lazy var normalShield: SKTexture? = def.shieldTexture
    private lazy var flashShield: SKTexture? = def.shieldArt.map { PixelArt.texture("sh_\(def.id)", $0, def.shieldPal, white: true) }
}
