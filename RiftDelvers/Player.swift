import SpriteKit

func entityZ(_ y: CGFloat) -> CGFloat { 100 - y / 10_000 }

// MARK: - Player

final class Player {
    let hero: HeroDef
    let node = SKNode()
    let body: SKSpriteNode
    let weapon = SKSpriteNode()
    let shadow: SKSpriteNode
    let bubble: SKSpriteNode
    let chargeRing: SKSpriteNode
    let hand: SKSpriteNode
    /// Non-rotating sheen over the Aegis bubble (follows the bubble's scale).
    let bubbleShine: SKSpriteNode
    /// Pulsing glow at the feet while Frenzy is active.
    let aura: SKSpriteNode
    var pos: CGPoint
    let radius: CGFloat = 10
    var dustClock: TimeInterval = 0

    var aim: CGFloat = 0
    var fireCD: TimeInterval = 0
    var invuln: TimeInterval = 0
    var sinceHit: TimeInterval = 10
    var armorTick: TimeInterval = 0
    var skillCD: TimeInterval = 0
    var skillCDMax: TimeInterval = 1
    var aegis: TimeInterval = 0
    var frenzy: TimeInterval = 0
    /// Adrenaline blessing: faster after a hit.
    var adrenaline: TimeInterval = 0
    var dashTime: TimeInterval = 0
    var dashDir: CGPoint = .zero
    var critShots = 0
    var charge: TimeInterval = 0
    var walkClock: TimeInterval = 0
    var swing: TimeInterval = 0
    var swingSide: CGFloat = 1
    var recoil: CGFloat = 0
    var flash: TimeInterval = 0
    var afterimageClock: TimeInterval = 0

    var idleClock: TimeInterval = 0
    var hoverClock: TimeInterval = 0
    private var fxClock: TimeInterval = 0
    private var emberClock: TimeInterval = 0
    private var ghostClock: TimeInterval = 0
    private var chronoDial: SKNode?
    private(set) var fallen = false
    private(set) var pose: HeroPose = .idle0

    /// Indexed by HeroPose.rawValue.
    private let poses: [SKTexture]
    private let flashPoses: [SKTexture]

    /// The 36pt-tall body is centred here so the feet rest on the shadow (y = -10).
    static let bodyY: CGFloat = 8

    init(hero: HeroDef, at p: CGPoint) {
        self.hero = hero
        pos = p
        poses = HeroPose.allCases.map { hero.poseTexture($0) }
        flashPoses = HeroPose.allCases.map { hero.poseTexture($0, white: true) }
        body = pixelSprite(poses[0])
        body.position = CGPoint(x: 0, y: Player.bodyY)
        shadow = pixelSprite(PixelArt.shadow)
        shadow.position = CGPoint(x: 0, y: -9)
        shadow.zPosition = -2
        bubble = pixelSprite(HeroFX.aegisRing(frame: 0))
        bubble.position = CGPoint(x: 0, y: 4)
        bubble.isHidden = true
        bubble.zPosition = 3
        bubbleShine = pixelSprite(HeroFX.aegisShine)
        bubbleShine.position = bubble.position
        bubbleShine.isHidden = true
        bubbleShine.zPosition = 3.1
        aura = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 70, height: 38))
        aura.color = UIColor(hex: 0xff3030)
        aura.colorBlendFactor = 1
        aura.blendMode = .add
        aura.position = CGPoint(x: 0, y: -8)
        aura.zPosition = -1
        aura.isHidden = true
        chargeRing = pixelSprite(PixelArt.ring(radius: 14, thickness: 1, color: 0xffffff))
        chargeRing.isHidden = true
        chargeRing.zPosition = 4
        hand = pixelSprite(PixelArt.texture("hand_\(hero.id)", Sprites.hand, ["k": 0x0d0b14, "s": hero.palette["s"] ?? 0xf0c09a]))
        hand.zPosition = 2
        weapon.zPosition = 1
        weapon.position = CGPoint(x: 2, y: 0)
        weapon.addChild(hand)
        node.addChild(aura)
        node.addChild(shadow)
        node.addChild(body)
        node.addChild(weapon)
        node.addChild(bubble)
        node.addChild(bubbleShine)
        node.addChild(chargeRing)
        node.position = p
    }

    func setWeapon(_ w: WeaponDef) {
        let t = w.texture
        weapon.texture = t
        weapon.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
        weapon.anchorPoint = w.icon.grip
        hand.position = .zero
    }

    var weaponLength: CGFloat { weapon.size.width * (1 - weapon.anchorPoint.x) }

    func updateVisual(_ dt: TimeInterval, moving: Bool, isMelee: Bool, arc: CGFloat) {
        node.position = pos
        node.zPosition = entityZ(pos.y)
        guard !fallen else { return }
        let left = cos(aim) < 0
        body.xScale = left ? -1 : 1
        if moving {
            walkClock += dt
            idleClock = 0
            pose = HeroPose.walk[Int(walkClock / 0.1) % HeroPose.walk.count]
        } else {
            walkClock = 0
            idleClock += dt
            pose = HeroPose.idle[Int(idleClock / 0.5) % HeroPose.idle.count]
        }
        body.texture = flash > 0 ? flashPoses[pose.rawValue] : poses[pose.rawValue]
        // Pixel-snapped offsets: the upper body sinks on contact frames, hovering heroes bob.
        let sink = CGFloat(pose.sink) * K.px
        var lift: CGFloat = 0
        if hero.hovers {
            hoverClock += dt
            lift = (sin(CGFloat(hoverClock) * 2.4) + 1).rounded() * K.px
            dustClock = 1  // no footstep dust while floating
        }
        body.position.y = Player.bodyY + lift
        updateWeaponPose(dt, isMelee: isMelee, arc: arc, left: left, sink: sink, lift: lift)
        body.alpha = invuln > 0 && Int(invuln * 20) % 2 == 0 ? 0.45 : 1
        updateSkillVisuals(dt)
    }

    // MARK: Skill visuals

    private func updateSkillVisuals(_ dt: TimeInterval) {
        fxClock += dt
        // Aegis: rotating rune rim + fixed sheen, flickers during its last second.
        let shielded = aegis > 0
        bubble.isHidden = !shielded
        bubbleShine.isHidden = !shielded
        if shielded {
            bubble.texture = HeroFX.aegisRing(frame: Int(fxClock * 14))
            let fading = aegis < 1 && Int(aegis * 12) % 2 == 0
            bubble.alpha = fading ? 0.3 : 0.95
            bubbleShine.alpha = fading ? 0.25 : 0.9
            bubbleShine.xScale = bubble.xScale
            bubbleShine.yScale = bubble.yScale
        }

        // Frenzy: red glow at the feet, a warm pulse on the body and rising embers.
        aura.isHidden = frenzy <= 0
        if frenzy > 0 {
            let pulse = CGFloat(sin(fxClock * 12))
            aura.alpha = 0.5 + 0.18 * pulse
            aura.xScale = 1 + 0.06 * pulse
            body.color = UIColor(hex: 0xff4a3a)
            body.colorBlendFactor = flash > 0 ? 0 : 0.2 + 0.1 * pulse
            emberClock -= dt
            if emberClock <= 0 {
                emberClock = 0.07
                spawnEmber()
            }
        } else if body.colorBlendFactor != 0 {
            body.colorBlendFactor = 0
        }

        // Shadowstep: the rig draws its own violet afterimages; keeping afterimageClock
        // positive leaves the scene's generic ghost spawner idle during the dash.
        if dashTime > 0 {
            afterimageClock = 1
            ghostClock -= dt
            if ghostClock <= 0 {
                ghostClock = 0.028
                spawnAfterimage()
            }
        } else {
            ghostClock = 0
        }
    }

    private func spawnAfterimage() {
        guard let world = node.parent else { return }
        let g = SKSpriteNode(texture: flashPoses[pose.rawValue], size: body.size)
        g.xScale = body.xScale
        g.position = pos + body.position
        g.zPosition = node.zPosition - 0.01
        g.color = UIColor(hex: 0x9a66ff)
        g.colorBlendFactor = 1
        g.alpha = 0.6
        let fade = SKAction.group([.fadeOut(withDuration: 0.26),
                                   .colorize(with: UIColor(hex: 0x3a1a7a), colorBlendFactor: 1, duration: 0.26)])
        g.run(.sequence([fade, .removeFromParent()]))
        world.addChild(g)
    }

    private func spawnEmber() {
        guard let world = node.parent else { return }
        let px = K.px * (Bool.random() ? 2 : 1)
        let e = SKSpriteNode(color: UIColor(hex: [0xff4a3a, 0xff8a2a, 0xffd06a].randomElement()!), size: CGSize(width: px, height: px))
        e.position = pos + CGPoint(x: rnd(-11, 11), y: rnd(-6, 18))
        e.zPosition = node.zPosition + 0.02
        let rise = SKAction.moveBy(x: rnd(-4, 4), y: rnd(14, 24), duration: 0.5)
        rise.timingMode = .easeOut
        e.run(.sequence([.group([rise, .sequence([.wait(forDuration: 0.25), .fadeOut(withDuration: 0.25)])]), .removeFromParent()]))
        world.addChild(e)
    }

    /// Ground clock face shown while Chrono Field runs.
    func showChronoDial() {
        chronoDial?.removeFromParent()
        let dial = SKNode()
        dial.position = CGPoint(x: 0, y: -8)
        dial.zPosition = -3
        dial.yScale = 0.55
        let face = pixelSprite(HeroFX.chronoFace)
        face.blendMode = .add
        face.alpha = 0.7
        dial.addChild(face)
        for (i, len) in [(0, 1.0), (1, 0.7)] {
            let h = pixelSprite(HeroFX.chronoHand)
            h.anchorPoint = CGPoint(x: 0, y: 0.5)
            h.xScale = CGFloat(len)
            h.blendMode = .add
            h.name = "hand\(i)"
            dial.addChild(h)
        }
        dial.setScale(0.2)
        dial.run(.scaleX(to: 1, y: 0.55, duration: 0.18))
        node.addChild(dial)
        chronoDial = dial
    }

    func updateChronoDial(_ dt: TimeInterval, active: Bool) {
        guard let dial = chronoDial else { return }
        if !active {
            chronoDial = nil
            dial.run(.sequence([.group([.fadeOut(withDuration: 0.25), .scaleX(to: 1.3, y: 0.7, duration: 0.25)]), .removeFromParent()]))
            return
        }
        // slow, ticking hands
        dial.childNode(withName: "hand0")?.zRotation -= CGFloat(dt) * 0.8
        if let h = dial.childNode(withName: "hand1") {
            h.zRotation = -CGFloat((fxClock * 2).rounded(.down)) * .pi / 6
        }
    }

    // MARK: Fallen

    /// Swap to the lying-down pose and drop the weapon (called once when the run is lost).
    func fall() {
        guard !fallen else { return }
        fallen = true
        let dir: CGFloat = body.xScale < 0 ? -1 : 1
        node.removeAllActions()
        node.zRotation = 0
        node.alpha = 1
        node.setScale(1)
        let t = poses[HeroPose.fallen.rawValue]
        body.removeAllActions()
        body.texture = t
        body.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
        body.alpha = 1
        body.colorBlendFactor = 0
        body.position = CGPoint(x: 0, y: 8)
        let drop = SKAction.moveTo(y: 0, duration: 0.14)
        drop.timingMode = .easeIn
        body.run(.sequence([drop, .moveTo(y: 2, duration: 0.06), .moveTo(y: 0, duration: 0.06)]))
        shadow.xScale = 1.35
        hand.isHidden = true
        weapon.removeAllActions()
        weapon.zPosition = -1
        let land = SKAction.group([.move(to: CGPoint(x: dir * 18, y: -10), duration: 0.2),
                                   .rotate(toAngle: dir > 0 ? 0.3 : .pi - 0.3, duration: 0.2, shortestUnitArc: true)])
        land.timingMode = .easeIn
        weapon.run(land)
        weapon.yScale = dir > 0 ? 1 : -1
        bubble.isHidden = true
        bubbleShine.isHidden = true
        aura.isHidden = true
        chargeRing.isHidden = true
    }
}
