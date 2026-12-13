import SpriteKit

// MARK: - Pickup

final class Pickup {
    enum Kind { case coin, energy, health }
    let kind: Kind
    let value: Int
    let node: SKSpriteNode
    var pos: CGPoint
    var vel: CGPoint
    var age: TimeInterval = 0
    var magnet = false
    var dead = false

    init(kind: Kind, value: Int, at p: CGPoint) {
        self.kind = kind
        self.value = value
        switch kind {
        case .coin: node = pixelSprite(Tex.coin)
        case .energy: node = pixelSprite(Tex.orb, scale: 1.2)
        case .health: node = pixelSprite(Tex.potion)
        }
        pos = p
        vel = .polar(rnd(0, .pi * 2), rnd(60, 170))
        node.position = p
        node.zPosition = 20
        switch kind {
        case .coin:
            node.run(.repeatForever(.sequence([.scaleX(to: 0.25, duration: 0.18), .scaleX(to: 1, duration: 0.18), .wait(forDuration: 0.5)])))
        case .energy:
            let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 26, height: 26))
            glow.color = UIColor(hex: 0x4fa8ff)
            glow.colorBlendFactor = 1
            glow.blendMode = .add
            glow.alpha = 0.55
            glow.zPosition = -1
            node.addChild(glow)
        case .health:
            break
        }
    }
}

// MARK: - Interactables

enum ShopGood { case weapon(WeaponDef), potion, energyPotion }

enum InteractKind {
    case weaponChest, rewardChest, bossChest
    case weapon(WeaponDef)
    case shop(ShopGood, Int)
    case mentor(MentorGood)
    case portal
    case shrine
    /// One end of a pair of gates a rift shift opens; leads to the other end.
    case riftGate(to: CGPoint)
}

final class Interactable {
    var kind: InteractKind
    let node = SKNode()
    var pos: CGPoint
    let prompt: TextNode
    var used = false
    var isGate: Bool { if case .riftGate = kind { return true }; return false }
    var reach: CGFloat = 50
    var sprite: SKSpriteNode?

    init(kind: InteractKind, at p: CGPoint) {
        self.kind = kind
        pos = p
        prompt = TextNode("", size: 10)
        prompt.position = CGPoint(x: 0, y: 34)
        prompt.zPosition = 400
        prompt.isHidden = true
        node.addChild(prompt)
        node.position = p
        node.zPosition = entityZ(p.y) - 1
    }
}

// MARK: - Hazard (telegraphed ground attack)

final class Hazard {
    let pos: CGPoint
    let radius: CGFloat
    var delay: TimeInterval
    let total: TimeInterval
    let damage: Int
    let node: SKSpriteNode
    let fill: SKSpriteNode
    var dead = false

    init(at p: CGPoint, radius: CGFloat, delay: TimeInterval, damage: Int, color: UInt32) {
        pos = p
        self.radius = radius
        self.delay = delay
        total = delay
        self.damage = damage
        let r = Int(radius / K.px)
        node = pixelSprite(PixelArt.ring(radius: r, thickness: 1, color: color))
        fill = pixelSprite(PixelArt.disc(radius: r, color: color, alpha: 0.35))
        fill.setScale(0.05)
        node.addChild(fill)
        node.position = p
        node.zPosition = 5
    }
}

// MARK: - Sentry (Tinker skill)

final class Sentry {
    let node: SKSpriteNode
    var pos: CGPoint
    var life: TimeInterval
    var cooldown: TimeInterval = 0
    let fireRate: TimeInterval

    init(at p: CGPoint, life: TimeInterval, fireRate: TimeInterval) {
        node = pixelSprite(PixelArt.texture("sentry", Sprites.turret, ["k": 0x1a1420, "M": 0xe39b3a, "a": 0x7ef0ff]), scale: 1.4)
        pos = p
        self.life = life
        self.fireRate = fireRate
        node.position = p
        node.zPosition = entityZ(p.y)
    }
}
