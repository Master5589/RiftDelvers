import SpriteKit

// MARK: - Stat bar

final class Bar: SKNode {
    private let width: CGFloat
    private let fill: SKSpriteNode
    private let label: TextNode
    private var last = (-1, -1)

    init(width: CGFloat, height: CGFloat, color: UInt32, icon: SKTexture) {
        self.width = width
        fill = SKSpriteNode(color: UIColor(hex: color), size: CGSize(width: width, height: height))
        label = TextNode("", size: 10)
        super.init()
        let iconNode = pixelSprite(icon)
        iconNode.position = CGPoint(x: -14, y: 0)
        addChild(iconNode)
        let border = SKSpriteNode(color: UIColor(hex: 0x0d0b14), size: CGSize(width: width + 4, height: height + 4))
        border.anchorPoint = CGPoint(x: 0, y: 0.5)
        border.position = CGPoint(x: -2, y: 0)
        addChild(border)
        let back = SKSpriteNode(color: UIColor(hex: 0x2a2436), size: CGSize(width: width, height: height))
        back.anchorPoint = CGPoint(x: 0, y: 0.5)
        addChild(back)
        let backShade = SKSpriteNode(color: UIColor(hex: 0x1a1524), size: CGSize(width: width, height: 2))
        backShade.anchorPoint = CGPoint(x: 0, y: 1)
        backShade.position = CGPoint(x: 0, y: height / 2)
        addChild(backShade)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        addChild(fill)
        let shine = SKSpriteNode(color: UIColor(hex: lighten(color, 0.4)), size: CGSize(width: width, height: 2))
        shine.anchorPoint = CGPoint(x: 0, y: 1)
        shine.position = CGPoint(x: 0, y: height / 2)
        fill.addChild(shine)
        let shade = SKSpriteNode(color: UIColor(hex: darken(color, 0.32)), size: CGSize(width: width, height: 2))
        shade.anchorPoint = CGPoint(x: 0, y: 0)
        shade.position = CGPoint(x: 0, y: -height / 2)
        fill.addChild(shade)
        label.position = CGPoint(x: Layout.snap(width / 2), y: 0)
        label.zPosition = 2
        addChild(label)
    }

    required init?(coder: NSCoder) { fatalError() }

    func set(_ v: Int, _ m: Int) {
        guard last != (v, m) else { return }
        last = (v, m)
        let f = m > 0 ? max(0, min(1, CGFloat(v) / CGFloat(m))) : 0
        // whole art pixels so the bar end stays crisp
        fill.xScale = (f * width / K.px).rounded() * K.px / width
        label.text = "\(v)/\(m)"
    }
}

// MARK: - Round button

final class RoundButton: SKNode {
    let radius: CGFloat
    private let base: SKSpriteNode
    let icon = SKSpriteNode()
    let caption = TextNode("", size: 11, color: UIColor(hex: 0x8fd0ff))
    private let cooldown = SKShapeNode()
    private var lastCD: CGFloat = -1
    private var iconKey = ""
    private var interactMode = false
    private var savedIcon: (SKTexture, CGFloat)?
    private let restAlpha: CGFloat

    init(radius: CGFloat, color: UInt32, alpha: CGFloat = 0.85) {
        self.radius = radius
        restAlpha = alpha
        base = pixelSprite(PixelArt.roundButton(radius: Int(radius / K.px), color: color))
        super.init()
        base.alpha = alpha
        addChild(base)
        icon.zPosition = 1
        addChild(icon)
        cooldown.fillColor = UIColor(white: 0, alpha: 0.55)
        cooldown.strokeColor = .clear
        cooldown.zPosition = 2
        addChild(cooldown)
        caption.position = CGPoint(x: 0, y: Layout.snap(-radius * 0.62))
        caption.zPosition = 3
        addChild(caption)
    }

    required init?(coder: NSCoder) { fatalError() }

    func hit(_ p: CGPoint) -> Bool { !isHidden && p.dist(position) <= radius + 14 }

    func setIcon(_ t: SKTexture, key: String, scale: CGFloat) {
        savedIcon = (t, scale)
        guard key != iconKey, !interactMode else { return }
        iconKey = key
        applyIcon(t, scale)
    }

    private func applyIcon(_ t: SKTexture, _ scale: CGFloat) {
        icon.texture = t
        // never larger than the button face, always whole device pixels per art pixel
        let maxSide = radius * 1.35
        var s = Layout.pixel(K.px * scale)
        while s > 1 / Layout.scale && max(t.size().width, t.size().height) * s > maxSide { s -= 1 / Layout.scale }
        icon.size = CGSize(width: t.size().width * s, height: t.size().height * s)
    }

    func setInteract(_ on: Bool) {
        guard on != interactMode else { return }
        interactMode = on
        if on {
            applyIcon(Tex.hand, 1.6)
            caption.isHidden = true
        } else {
            iconKey = ""
            if let (t, s) = savedIcon { applyIcon(t, s) }
            caption.isHidden = false
        }
    }

    func setCooldown(_ f: CGFloat) {
        let q = (f * 40).rounded() / 40
        guard q != lastCD else { return }
        lastCD = q
        if q <= 0 { cooldown.path = nil; return }
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addArc(center: .zero, radius: radius - 3, startAngle: .pi / 2, endAngle: .pi / 2 + q * .pi * 2, clockwise: false)
        path.closeSubpath()
        cooldown.path = path
    }

    func setPressed(_ p: Bool) {
        base.alpha = p ? 1 : restAlpha
        setScale(p ? 0.92 : 1)
    }
}

// MARK: - Virtual joystick

final class Joystick: SKNode {
    private let base = pixelSprite(PixelArt.ring(radius: 27, thickness: 2, color: 0xffffff, alpha: 0.4))
    private let inner = pixelSprite(PixelArt.ring(radius: 25, thickness: 1, color: 0x000000, alpha: 0.35))
    private let pad = pixelSprite(PixelArt.disc(radius: 26, color: 0x000000, alpha: 0.2))
    private let knob = pixelSprite(PixelArt.roundButton(radius: 12, color: 0xb8b0d0))
    var home: CGPoint = .zero
    private let maxR: CGFloat = 54

    override init() {
        super.init()
        addChild(pad)
        addChild(inner)
        addChild(base)
        knob.alpha = 0.9
        addChild(knob)
        alpha = 0.45
    }

    required init?(coder: NSCoder) { fatalError() }

    func begin(at p: CGPoint) {
        position = p
        knob.position = .zero
        alpha = 1
    }

    func move(to p: CGPoint) -> CGPoint {
        let d = p - position
        let l = min(d.length, maxR)
        let n = d.normalized
        knob.position = Layout.snap(n * l)
        let mag = l / maxR
        return mag < 0.15 ? .zero : n * min(1, mag * 1.2)
    }

    func end() {
        position = home
        knob.position = .zero
        alpha = 0.45
    }
}

// MARK: - Minimap

final class Minimap: SKNode {
    private let cell: CGFloat = 10
    private let gap: CGFloat = 6
    private let content = SKNode()
    let bg: PixelPanel
    var span: CGFloat { CGFloat(DungeonGenerator.N) * (cell + gap) + 10 }

    override init() {
        let side = CGFloat(DungeonGenerator.N) * 16 + 10
        bg = PixelPanel(size: CGSize(width: side, height: side), fill: 0x120e1c, border: 0x2e2744, alpha: 0.72)
        super.init()
        addChild(bg)
        addChild(content)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func color(_ r: Room) -> UInt32 {
        switch r.type {
        case .start: return 0x6ee06e
        case .combat: return r.breach != nil && !r.cleared ? 0xff5ad8 : (r.cleared ? 0x8a86a0 : 0xe0dcf0)
        case .treasure: return 0xf2c94c
        case .shop: return 0xffa53a
        case .shrine: return 0xe0384a
        case .boss: return 0xff4d5e
        case .portal: return 0xc77dff
        }
    }

    private func spot(_ gx: Int, _ gy: Int, _ c: CGPoint) -> CGPoint {
        CGPoint(x: (CGFloat(gx) - c.x) * (cell + gap), y: (CGFloat(gy) - c.y) * (cell + gap))
    }

    func update(_ level: Level, current: Room?) {
        content.removeAllChildren()
        var grid: [Int: Room] = [:]
        for r in level.rooms { grid[r.gx * 100 + r.gy] = r }
        func neighbor(_ r: Room, _ d: Dir) -> Room? { grid[(r.gx + d.dx) * 100 + r.gy + d.dy] }

        var known = Set<Int>()
        for r in level.rooms where r.visited {
            known.insert(r.id)
            for d in r.links { if let n = neighbor(r, d) { known.insert(n.id) } }
        }
        // centre the explored part of the map inside the frame (whole cells keep it on the pixel grid)
        let shown = level.rooms.filter { known.contains($0.id) }
        var c = CGPoint(x: CGFloat(DungeonGenerator.N - 1) / 2, y: CGFloat(DungeonGenerator.N - 1) / 2)
        if let x0 = shown.map(\.gx).min(), let x1 = shown.map(\.gx).max(), let y0 = shown.map(\.gy).min(), let y1 = shown.map(\.gy).max() {
            c = CGPoint(x: CGFloat(x0 + x1) / 2, y: CGFloat(y0 + y1) / 2)
        }
        for r in level.rooms where r.visited {
            for d in r.links where d == .right || d == .up || !(neighbor(r, d)?.visited ?? false) {
                let a = spot(r.gx, r.gy, c)
                let b = spot(r.gx + d.dx, r.gy + d.dy, c)
                let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                let horiz = d == .left || d == .right
                let link = SKSpriteNode(color: UIColor(hex: 0xb8b0d0, alpha: 0.7), size: horiz ? CGSize(width: gap + 2, height: 2) : CGSize(width: 2, height: gap + 2))
                link.position = mid
                content.addChild(link)
            }
        }
        for r in level.rooms where known.contains(r.id) {
            let p = spot(r.gx, r.gy, c)
            let outline = SKSpriteNode(color: UIColor(hex: 0x0d0b14), size: CGSize(width: cell + 4, height: cell + 4))
            outline.position = p
            content.addChild(outline)
            let col = color(r)
            let n = SKSpriteNode(color: UIColor(hex: r.visited ? col : darken(col, 0.55)), size: CGSize(width: cell, height: cell))
            n.position = p
            content.addChild(n)
            let lit = SKSpriteNode(color: UIColor(hex: lighten(col, 0.45), alpha: r.visited ? 1 : 0.3), size: CGSize(width: cell, height: 2))
            lit.position = CGPoint(x: p.x, y: p.y + cell / 2 - 1)
            content.addChild(lit)
            if r === current {
                let mark = pixelSprite(PixelArt.texture("mmcur2", ["kkkkkkkkk", "k.......k", "k.......k", "k.......k", "k.......k",
                                                                    "k.......k", "k.......k", "k.......k", "kkkkkkkkk"], ["k": 0xffffff]))
                mark.position = p
                mark.run(.repeatForever(.sequence([.fadeAlpha(to: 0.35, duration: 0.45), .fadeAlpha(to: 1, duration: 0.45)])))
                content.addChild(mark)
            }
        }
    }
}

// MARK: - HUD

final class HUD: SKNode {
    private var size: CGSize
    private unowned let state: RunState
    private static let barW: CGFloat = 128
    private let statsPanel = panel(CGSize(width: 178, height: 76), fill: 0x17131f, border: 0x2e2744, alpha: 0.86)
    private let hpBar = Bar(width: HUD.barW, height: 14, color: 0xe0384a, icon: Tex.heart)
    private let armorBar = Bar(width: HUD.barW, height: 14, color: 0x9aa2b4, icon: Tex.shield)
    private let energyBar = Bar(width: HUD.barW, height: 14, color: 0x3a8cff, icon: Tex.bolt)
    private let goldIcon = pixelSprite(Tex.coin)
    private let goldLabel = TextNode("0", size: 14, color: UIColor(hex: 0xf5c542), align: .left)
    private let floorPill = PillLabel("", size: 12, color: UIColor(hex: 0xf4f0ff))
    private let trialLabel = TextNode("", size: 10, color: UIColor(hex: 0xd0c0ff), align: .left)
    private let trialBack = SKSpriteNode(color: UIColor(hex: 0x0d0b14, alpha: 0.55), size: .zero)
    private let pauseButton = RoundButton(radius: 18, color: 0x3a3250)
    private let vignetteShade = SKSpriteNode(texture: PixelArt.vignette)
    let minimap = Minimap()
    let joystick = Joystick()
    let attackButton = RoundButton(radius: 46, color: 0xc8403a)
    private let skillButton = RoundButton(radius: 32, color: 0x3a62b8)
    private let swapButton = RoundButton(radius: 24, color: 0x3a3250)
    private let bossBar = SKNode()
    private static let bossW: CGFloat = 300
    private let bossFill = SKSpriteNode(color: UIColor(hex: 0xe0384a), size: CGSize(width: HUD.bossW, height: 10))
    private let bossName = TextNode("", size: 12, color: UIColor(hex: 0xffd0d0))
    private let targetMarker = pixelSprite(PixelArt.reticle)
    private let vignette = SKSpriteNode(color: UIColor(hex: 0xff2a2a), size: CGSize(width: 10, height: 10))
    private var toastNode: SKNode?
    private var bannerNode: SKNode?
    private var lastGold = -1
    private var lastTrial = ""
    enum CoachTarget { case joystick, attack, skill, swap }
    private var coachNode: SKNode?
    private var coachArgs: (String, CoachTarget?)?

    init(size: CGSize, state: RunState, level: Level) {
        self.size = size
        self.state = state
        super.init()
        zPosition = 500

        vignetteShade.zPosition = -40
        addChild(vignetteShade)
        addChild(statsPanel)
        for b in [hpBar, armorBar, energyBar] { statsPanel.addChild(b) }
        let bx = Layout.snap(-178 / 2 + 36)
        hpBar.position = CGPoint(x: bx, y: 22)
        armorBar.position = CGPoint(x: bx, y: 0)
        energyBar.position = CGPoint(x: bx, y: -22)
        addChild(goldIcon)
        addChild(goldLabel)
        trialBack.anchorPoint = CGPoint(x: 0, y: 1)
        trialBack.zPosition = -1
        addChild(trialBack)
        addChild(trialLabel)
        addChild(floorPill)
        floorPill.text = "\(state.floorName)  \(state.biomeName)"

        let glyph = pixelSprite(PixelArt.pauseGlyph)
        glyph.zPosition = 2
        pauseButton.addChild(glyph)
        addChild(pauseButton)

        addChild(minimap)
        minimap.update(level, current: level.rooms.first { $0.type == .start })
        addChild(joystick)
        addChild(attackButton)
        addChild(skillButton)
        addChild(swapButton)
        skillButton.setIcon(state.hero.skillIcon, key: "skill", scale: 1.6)
        skillButton.caption.isHidden = true
        swapButton.caption.isHidden = true

        let frame = panel(CGSize(width: HUD.bossW + 16, height: 44), fill: 0x17131f, border: 0x5a2030, alpha: 0.85)
        frame.position = CGPoint(x: 0, y: 6)
        bossBar.addChild(frame)
        let bossBG = SKSpriteNode(color: UIColor(hex: 0x0d0b14), size: CGSize(width: HUD.bossW + 4, height: 14))
        bossBar.addChild(bossBG)
        let bossBack = SKSpriteNode(color: UIColor(hex: 0x3a1a20), size: CGSize(width: HUD.bossW, height: 10))
        bossBar.addChild(bossBack)
        bossFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        bossFill.position = CGPoint(x: -HUD.bossW / 2, y: 0)
        let bossShine = SKSpriteNode(color: UIColor(hex: 0xff8a8a), size: CGSize(width: HUD.bossW, height: 2))
        bossShine.anchorPoint = CGPoint(x: 0, y: 1)
        bossShine.position = CGPoint(x: 0, y: 5)
        bossFill.addChild(bossShine)
        bossBar.addChild(bossFill)
        bossName.position = CGPoint(x: 0, y: 16)
        bossBar.addChild(bossName)
        bossBar.isHidden = true
        addChild(bossBar)

        targetMarker.zPosition = -5
        targetMarker.isHidden = true
        targetMarker.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.35), .scale(to: 1, duration: 0.35)])))
        addChild(targetMarker)

        vignette.alpha = 0
        vignette.zPosition = -20
        addChild(vignette)

        layout(size)
    }

    required init?(coder: NSCoder) { fatalError() }

    func layout(_ s: CGSize) {
        size = s
        let safe = Layout.safe
        let left = Layout.snap(-s.width / 2 + max(12, safe.left + 4))
        let right = Layout.snap(s.width / 2 - max(12, safe.right + 4))
        let top = Layout.snap(s.height / 2 - max(8, safe.top))
        let bottom = Layout.snap(-s.height / 2 + max(10, safe.bottom))

        statsPanel.position = CGPoint(x: left + 89, y: top - 38)
        goldIcon.position = CGPoint(x: left + 14, y: top - 96)
        goldLabel.position = CGPoint(x: left + 28, y: top - 96)
        trialLabel.position = CGPoint(x: left + 4, y: top - 114)
        floorPill.position = CGPoint(x: 0, y: top - 14)
        bossBar.position = CGPoint(x: 0, y: top - 66)
        pauseButton.position = CGPoint(x: right - 18, y: top - 20)
        minimap.position = CGPoint(x: right - 44 - minimap.span / 2, y: top - 4 - minimap.span / 2)
        attackButton.position = CGPoint(x: right - 62, y: bottom + 70)
        skillButton.position = CGPoint(x: right - 156, y: bottom + 40)
        swapButton.position = CGPoint(x: right - 44, y: bottom + 158)
        joystick.home = CGPoint(x: left + 96, y: bottom + 86)
        joystick.end()
        vignette.size = CGSize(width: s.width + 40, height: s.height + 40)
        vignetteShade.size = CGSize(width: s.width * 1.1, height: s.height * 1.25)
        updateTrialBack()
        if let (text, target) = coachArgs { coachArgs = nil; coach(text, target: target) }
    }

    /// Tutorial hint above the hero, with a pulsing ring on the control it is about. nil hides it.
    func coach(_ text: String?, target: CoachTarget? = nil) {
        guard text != coachArgs?.0 || target != coachArgs?.1 else { return }
        coachNode?.removeFromParent()
        coachNode = nil
        coachArgs = text.map { ($0, target) }
        guard let text else { return }
        let n = SKNode()
        n.zPosition = 45   // under toasts, which are brief
        let pill = PillLabel(text, size: 13, color: UIStyle.textHi, border: 0xf2c94c, alpha: 0.9)
        pill.position = CGPoint(x: 0, y: Layout.snap(size.height * 0.2))
        n.addChild(pill)
        if let target {
            let (p, r): (CGPoint, CGFloat)
            switch target {
            case .joystick: (p, r) = (joystick.home, 54)
            case .attack: (p, r) = (attackButton.position, attackButton.radius)
            case .skill: (p, r) = (skillButton.position, skillButton.radius)
            case .swap: (p, r) = (swapButton.position, swapButton.radius)
            }
            let ring = pixelSprite(PixelArt.ring(radius: Int(r / K.px) + 4, thickness: 2, color: 0xf2c94c))
            ring.position = p
            ring.run(.repeatForever(.sequence([.group([.scale(to: 1.12, duration: 0.5), .fadeAlpha(to: 0.35, duration: 0.5)]),
                                               .group([.scale(to: 1, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])])))
            n.addChild(ring)
        }
        n.alpha = 0
        n.run(.fadeIn(withDuration: 0.2))
        n.isHidden = toastNode?.parent != nil
        addChild(n)
        coachNode = n
    }

    func pauseHit(_ p: CGPoint) -> Bool { pauseButton.hit(p) }
    func skillHit(_ p: CGPoint) -> Bool { skillButton.hit(p) }
    func swapHit(_ p: CGPoint) -> Bool { swapButton.hit(p) }

    func setTarget(_ delta: CGPoint?) {
        if let d = delta {
            targetMarker.isHidden = false
            targetMarker.position = Layout.snap(d * (1 / K.camScale))
        } else {
            targetMarker.isHidden = true
        }
    }

    private func updateTrialBack() {
        trialBack.isHidden = trialLabel.text.isEmpty
        trialBack.size = CGSize(width: Layout.snap(trialLabel.width + 8), height: Layout.snap(trialLabel.height + 4))
        trialBack.position = CGPoint(x: trialLabel.position.x - 4, y: trialLabel.position.y + trialLabel.height / 2 + 2)
    }

    func refresh(_ g: GameScene) {
        let s = state
        hpBar.set(s.hp, s.maxHP)
        armorBar.set(s.armor, s.maxArmor)
        energyBar.set(s.energy, s.maxEnergy)
        if s.gold != lastGold {
            lastGold = s.gold
            goldLabel.text = "\(s.gold)"
        }
        if let t = s.trial {
            let text = t.done ? "Trial complete!" : (t.failed ? "Trial failed" : t.text)
            if text != lastTrial {
                lastTrial = text
                trialLabel.text = text
                trialLabel.color = t.done ? UIColor(hex: 0x7ef0c0) : (t.failed ? UIColor(hex: 0xff6a6a) : UIColor(hex: 0xd0c0ff))
                updateTrialBack()
            }
        } else if !lastTrial.isEmpty || !trialLabel.text.isEmpty {
            lastTrial = ""
            trialLabel.text = ""
            updateTrialBack()
        }

        let w = s.weapon
        let tw = w.texture.size().width
        attackButton.setIcon(w.texture, key: w.id, scale: tw > 21 ? 1.0 : (tw > 14 ? 1.25 : 1.6))
        attackButton.caption.text = w.energy > 0 ? "\(w.energy)" : ""
        if s.weapons.count > 1 {
            swapButton.isHidden = false
            let other = s.weapons[1 - s.slot]
            let ow = other.texture.size().width
            swapButton.setIcon(other.texture, key: other.id, scale: ow > 21 ? 0.55 : (ow > 14 ? 0.7 : 1))
        } else {
            swapButton.isHidden = true
        }
        let p = g.player!
        skillButton.setCooldown(p.skillCD > 0 ? CGFloat(p.skillCD / max(0.1, p.skillCDMax)) : 0)

        if let b = g.bossEnemy, !b.dead {
            let f = max(0, CGFloat(b.hp) / CGFloat(b.maxHP))
            bossFill.xScale = (f * HUD.bossW / K.px).rounded() * K.px / HUD.bossW
        }
    }

    func showBoss(_ name: String) {
        bossName.text = name
        bossFill.xScale = 1
        bossBar.isHidden = false
        bossBar.alpha = 0
        bossBar.run(.fadeIn(withDuration: 0.4))
    }

    func hideBoss() { bossBar.run(.sequence([.fadeOut(withDuration: 0.4), .hide()])) }

    func toast(_ text: String, color: UIColor = .white, small: Bool = false) {
        toastNode?.removeFromParent()
        let maxW = min(560, size.width - 200)
        let t = TextNode(text, size: small ? 12 : 14, color: color, wrap: maxW)
        let n = SKNode()
        let back = PixelPanel(size: CGSize(width: Layout.snap(t.width + 24), height: Layout.snap(t.height + 12)),
                              fill: 0x120e1c, border: 0x2e2744, alpha: 0.82)
        n.addChild(back)
        n.addChild(t)
        n.position = CGPoint(x: 0, y: Layout.snap(size.height * 0.2))
        n.zPosition = 50
        n.setScale(0.7)
        // the tutorial hint sits in the same spot: step aside while the toast shows
        coachNode?.isHidden = true
        n.run(.sequence([.scale(to: 1, duration: 0.1), .wait(forDuration: small ? 0.9 : 1.8), .fadeOut(withDuration: 0.3),
                         .run { [weak self] in self?.coachNode?.isHidden = false }, .removeFromParent()]))
        addChild(n)
        toastNode = n
    }

    func banner(_ title: String, sub: String = "", color: UIColor = .white) {
        bannerNode?.removeFromParent()
        let n = SKNode()
        n.zPosition = 60
        let maxW = size.width - 80
        let t = fittedText(title, size: 26, maxWidth: maxW, color: color)
        var st: TextNode?
        if !sub.isEmpty { st = TextNode(sub, size: 11, color: UIColor(white: 0.88, alpha: 1), wrap: maxW) }
        let h = Layout.snap(t.height + (st.map { $0.height + 10 } ?? 0) + 26)
        let strip = SKSpriteNode(color: UIColor(hex: 0x0d0b14, alpha: 0.66), size: CGSize(width: size.width + 40, height: h))
        n.addChild(strip)
        for sy in [h / 2 - 1, -h / 2 + 1] {
            let line = SKSpriteNode(color: color.withAlphaComponent(0.55), size: CGSize(width: size.width + 40, height: 2))
            line.position = CGPoint(x: 0, y: sy)
            n.addChild(line)
        }
        let titleY = st == nil ? 0 : Layout.snap((st!.height + 10) / 2)
        t.position = CGPoint(x: 0, y: titleY)
        n.addChild(t)
        if let st {
            st.position = CGPoint(x: 0, y: Layout.snap(titleY - t.height / 2 - 10 - st.height / 2 + 2))
            n.addChild(st)
        }
        n.position = CGPoint(x: 0, y: Layout.snap(size.height * 0.06))
        n.alpha = 0
        n.run(.sequence([.fadeIn(withDuration: 0.25), .wait(forDuration: 2.0), .fadeOut(withDuration: 0.4), .removeFromParent()]))
        addChild(n)
        bannerNode = n
    }

    func flashDamage(armorOnly: Bool) {
        vignette.color = armorOnly ? UIColor(hex: 0x9aa2b4) : UIColor(hex: 0xff2a2a)
        vignette.removeAllActions()
        vignette.alpha = armorOnly ? 0.12 : 0.26
        vignette.run(.fadeOut(withDuration: 0.35))
    }
}
