import SpriteKit

final class GameScene: SKScene {
    let state: RunState
    var level: Level!
    let world = SKNode()
    let cam = SKCameraNode()
    var hud: HUD!
    var player: Player!

    var enemies: [Enemy] = []
    var projectiles: [Projectile] = []
    var pickups: [Pickup] = []
    var interactables: [Interactable] = []
    var hazards: [Hazard] = []
    var sentries: [Sentry] = []
    var crates: [Int: (node: SKSpriteNode, hp: Int)] = [:]
    var doorNodes: [SKSpriteNode] = []

    var currentRoom: Room?
    var encounter: Room?
    var nearby: Interactable?
    var bossEnemy: Enemy?
    var modal: Overlay?
    var gameOver = false
    var chrono: TimeInterval = 0
    var chronoTint: SKSpriteNode?
    var shakeAmount: CGFloat = 0
    /// Smoothed (unsnapped) camera focus; the camera itself sits on the art-pixel grid.
    var camFocus: CGPoint = .zero
    /// Freeze frames: the world holds still this long on big hits (see `freeze`).
    var hitStop: TimeInterval = 0
    /// Soft lighting: darkens the floor and walls away from the hero (z 1: above the level art at 0, below
    /// torches, warnings, pickups and characters, which all stay at full brightness).
    let shade = SKSpriteNode(texture: PixelArt.lightPool)
    var floorTime: TimeInterval = 0
    /// Rift shifts so far on this floor, and seconds spent fighting a timed breach (see RiftShift.swift).
    var riftShifts = 0
    var breachClock: TimeInterval = 0
    var riftMeter: RiftMeter?
    var noEnergyCooldown: TimeInterval = 0
    /// First-launch coaching (see Tutorial.swift); nil when not teaching.
    var tutorialStep: Int?
    var tutorialClock: TimeInterval = 0
    /// A one-time tip shown after the tutorial (see Tutorial.swift): text, highlighted control, seconds left.
    var tip: (text: String, target: HUD.CoachTarget?, time: TimeInterval)?
    private var lastTime: TimeInterval = 0
    private var built = false

    // Input
    var joyTouch: UITouch?
    var attackTouch: UITouch?
    var attackHeld = false
    var attackPressed = false
    var suppressAttack = false
    var moveVec: CGPoint = .zero
    let padFocus = PadFocus()
    /// A button that closed a menu is still held: ignore it until released (no stray shot or purchase).
    var padHoldOff = false

    var enemyTimeScale: CGFloat { chrono > 0 ? (state.skillLevel > 1 && state.hero.skill == .chrono ? 0.15 : 0.3) : 1 }

    init(size: CGSize, state: RunState) {
        self.state = state
        super.init(size: size)
        scaleMode = .resizeFill
    }

    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        Layout.adopt(view)
        backgroundColor = UIColor(hex: 0x0b0a10)
        // checkpoint the run as it enters this floor, so it survives iOS closing the app
        RunSave.store(state)
        state.weapons.forEach(Codex.discover)
        Audio.shared.playMusic(state.biome)
        NotificationCenter.default.addObserver(self, selector: #selector(appWillResignActive),
                                               name: UIApplication.willResignActiveNotification, object: nil)

        var layoutRNG = state.rng(0)   // the same layout for everyone on the daily run
        level = DungeonGenerator.generate(stage: state.stage, floor: state.floor, biome: state.biome, seed: layoutRNG.next())
        addChild(world)
        world.addChild(LevelRenderer.build(level))
        shade.blendMode = .multiply
        shade.zPosition = 1
        world.addChild(shade)
        buildCrates()
        for spot in LevelRenderer.torchSpots(level) { addTorch(at: spot) }

        camera = cam
        cam.setScale(K.camScale)
        addChild(cam)

        let start = level.rooms.first { $0.type == .start }!
        player = Player(hero: state.hero, at: start.center)
        player.setWeapon(state.weapon)
        world.addChild(player.node)
        camFocus = player.pos
        cam.position = snappedCamera(player.pos)

        hud = HUD(size: size, state: state, level: level)
        cam.addChild(hud)

        populateRooms()
        startFloor()
        setupWorldExtras()      // biome / room systems   (GameScene+World.swift)
        setupMonsterExtras()    // monster systems        (GameScene+Enemies.swift)
        setupHeroExtras()       // hero systems           (GameScene+Skills.swift)
        setupWeaponExtras()     // weapon systems         (GameScene+Combat.swift)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        hud?.layout(size)
        modal?.layout(size)
    }

    override func willMove(from view: SKView) {
        NotificationCenter.default.removeObserver(self, name: UIApplication.willResignActiveNotification, object: nil)
    }

    /// Notification shade, incoming call, app switcher...: freeze the fight behind the pause menu.
    @objc private func appWillResignActive() {
        guard built, !gameOver else { return }
        // the app may be closed from here: a resumed floor must not give back HP lost on it
        RunSave.lowerHP(to: state.hp)
        presentPause(sound: false)
    }

    // MARK: - Loop

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(1.0 / 30, currentTime - lastTime)
        lastTime = currentTime
        guard built else { return }
        let pad = Gamepad.shared.poll()
        if let m = modal, !Debug.autoplay {
            padHoldOff = true
            if m is PauseOverlay && (pad.pressed.contains(.pause) || pad.pressed.contains(.back)) {
                Audio.shared.play(.select)
                dismissModal()
            } else if let b = padFocus.handle(pad, buttons: m.buttons, in: m) {
                b.activate()
            }
            hud.refresh(self)
            return
        }
        if Debug.autoplay, let m = modal { m.buttons.first?.onTap() }
        if modal != nil {
            hud.refresh(self)
            return
        }
        if hitStop > 0 { hitStop -= dt; hud.refresh(self); return }
        if tutorialStep != nil { updateTutorial(dt) } else if tip != nil { updateTip(dt) }

        if !gameOver && pad.active { applyPad(pad) }
        if modal != nil { return }   // the controller just paused

        if !gameOver {
            state.playTime += dt
            floorTime += dt
            if Debug.autoplay && joyTouch == nil { autoplayTick(dt) }
            updatePlayer(dt)
            checkRooms()
        }
        updateEnemies(dt)
        updateSentries(dt)
        updateProjectiles(dt)
        updateHazards(dt)
        updatePickups(dt)
        updateWorldExtras(dt)
        updateMonsterExtras(dt)
        updateHeroExtras(dt)
        updateWeaponExtras(dt)
        if !gameOver {
            updateInteractables()
            updateEncounter()
            updateTrialTimer()
        }
        if chrono > 0 {
            chrono -= dt
            if chrono <= 0 { chronoTint?.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()])); chronoTint = nil }
        }
        noEnergyCooldown -= dt
        updateCamera(dt)
        hud.refresh(self)
        attackPressed = false
    }

    /// Runs `block` after `delay` of game time. It runs on `world`, so it waits while a menu pauses the game
    /// (a scene-level wait would keep counting behind the pause menu).
    func after(_ delay: TimeInterval, _ block: @escaping () -> Void) {
        world.run(.wait(forDuration: delay), completion: block)
    }

    private func updateCamera(_ dt: TimeInterval) {
        let aimOffset = CGPoint.polar(player.aim, 36)
        let target = player.pos + aimOffset
        let k = CGFloat(min(1, dt * 7))
        camFocus = camFocus + (target - camFocus) * k
        var p = camFocus
        if shakeAmount > 0.3 {
            p += CGPoint(x: rnd(-shakeAmount, shakeAmount), y: rnd(-shakeAmount, shakeAmount))
            shakeAmount *= CGFloat(pow(0.002, dt))
        } else {
            shakeAmount = 0
        }
        cam.position = snappedCamera(p)
        let reach = max(size.width, size.height) * 1.5
        shade.size = CGSize(width: reach, height: reach * 0.8)
        shade.position = player.pos
    }

    /// Camera positions on the art-pixel grid so tiles never land between device pixels (no shimmer).
    private func snappedCamera(_ p: CGPoint) -> CGPoint {
        let g = K.px
        return CGPoint(x: (p.x / g).rounded() * g, y: (p.y / g).rounded() * g)
    }

    func shake(_ amount: CGFloat) { shakeAmount = max(shakeAmount, amount) }

    /// A freeze frame plus shake, scaled to how big the moment is, so shake keeps meaning something:
    /// crit 0.02s / no shake, elite kill 0.05s / 6, player hit 0.06s / 8, boss enrage or kill 0.12s / 14.
    func freeze(_ seconds: TimeInterval, shake amount: CGFloat = 0) {
        hitStop = max(hitStop, seconds)
        if amount > 0 { shake(amount) }
    }

    private func addTorch(at p: CGPoint) {
        let b = level.biome
        let n = SKNode()
        // centred on the 24px wall face (16px tile + 8px above it)
        n.position = p + CGPoint(x: 0, y: 6)
        n.zPosition = 9
        let bracket = pixelSprite(PixelArt.bracket)
        bracket.position = CGPoint(x: 0, y: -7)
        n.addChild(bracket)
        let flame = pixelSprite(PixelArt.flame(b, frame: 0))
        flame.position = CGPoint(x: 0, y: 6)
        flame.run(.repeatForever(.animate(with: [PixelArt.flame(b, frame: 0), PixelArt.flame(b, frame: 1)],
                                          timePerFrame: Double.random(in: 0.12...0.18))))
        n.addChild(flame)
        // subtle warm pool of light on the wall and the floor in front of it
        let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 150, height: 120))
        glow.color = UIColor(hex: LevelRenderer.palette(b).torch)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.16   // above the floor shade now, so a little goes a long way
        glow.position = CGPoint(x: 0, y: -22)
        glow.zPosition = -1
        glow.run(.repeatForever(.sequence([.fadeAlpha(to: 0.12, duration: Double.random(in: 0.3...0.45)),
                                           .fadeAlpha(to: 0.17, duration: 0.3)])))
        n.addChild(glow)
        let halo = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 34, height: 34))
        halo.color = glow.color
        halo.colorBlendFactor = 1
        halo.blendMode = .add
        halo.alpha = 0.35
        halo.position = CGPoint(x: 0, y: 7)
        halo.zPosition = -1
        n.addChild(halo)
        world.addChild(n)
    }

    // MARK: - Player

    private func updatePlayer(_ dt: TimeInterval) {
        let p = player!
        p.fireCD -= dt
        p.skillCD -= dt
        p.invuln -= dt
        p.sinceHit += dt
        p.flash -= dt
        p.swing -= dt
        if p.aegis > 0 { p.aegis -= dt }
        if p.frenzy > 0 { p.frenzy -= dt }
        if p.adrenaline > 0 { p.adrenaline -= dt }

        // Armor regeneration
        let quick = state.has(.quickRecharge), slow = state.armorRegenSlowdown
        if state.dailyRule.armorRegen && p.sinceHit > (quick ? 1.5 : 3.0) * slow && state.armor < state.maxArmor {
            p.armorTick += dt
            if p.armorTick >= (quick ? 0.5 : 1.0) * slow {
                p.armorTick = 0
                state.armor += 1
            }
        } else {
            p.armorTick = 0
        }

        // Movement
        var speed = state.hero.speed * state.dailyRule.speedBoost
        if state.has(.swiftness) { speed *= 1.15 }
        if p.frenzy > 0 { speed *= 1.3 }
        if p.adrenaline > 0 { speed *= 1.4 }
        let delta: CGPoint
        if p.dashTime > 0 {
            p.dashTime -= dt
            delta = p.dashDir * (900 * CGFloat(dt))
            p.afterimageClock -= dt
            if p.afterimageClock <= 0 {
                p.afterimageClock = 0.03
                let ghost = SKSpriteNode(texture: p.body.texture, size: p.body.size)
                ghost.xScale = p.body.xScale
                ghost.position = p.pos + p.body.position
                ghost.zPosition = p.node.zPosition - 0.01
                ghost.color = UIColor(hex: 0xb07dff)
                ghost.colorBlendFactor = 1
                ghost.alpha = 0.6
                ghost.run(.sequence([.fadeOut(withDuration: 0.25), .removeFromParent()]))
                world.addChild(ghost)
            }
        } else {
            delta = moveVec * (speed * CGFloat(dt))
        }
        level.move(&p.pos, radius: p.radius, by: delta)
        if moveVec.length > 0.2 || p.dashTime > 0 {
            p.dustClock -= dt
            if p.dustClock <= 0 {
                p.dustClock = 0.22
                let puff = pixelSprite(PixelArt.disc(radius: 3, color: 0xd8d0e0, alpha: 0.55))
                puff.position = p.pos + CGPoint(x: rnd(-4, 4), y: -10)
                puff.zPosition = 5
                puff.run(.sequence([.group([.scale(to: 1.8, duration: 0.35), .fadeOut(withDuration: 0.35),
                                            .moveBy(x: 0, y: 6, duration: 0.35)]), .removeFromParent()]))
                world.addChild(puff)
            }
        }

        // Aim
        let target = autoTarget()
        if let t = target {
            p.aim = (t.pos - p.pos).angle
        } else if moveVec.length > 0.2 {
            p.aim = moveVec.angle
        }
        hud.setTarget(target.map { $0.pos - cam.position })

        handleAttack(dt)

        let w = state.weapon
        p.updateVisual(dt, moving: moveVec.length > 0.1 || p.dashTime > 0, isMelee: w.kind == .melee && w.mech == .none, arc: w.arc)
        p.chargeRing.isHidden = p.charge <= 0
        if p.charge > 0 && w.chargeTime > 0 {
            let f = CGFloat(p.charge / w.chargeTime)
            p.chargeRing.setScale(1.6 - 0.6 * f)
            p.chargeRing.alpha = 0.4 + 0.6 * f
            p.chargeRing.color = f >= 1 ? UIColor(hex: 0xffe066) : .white
            p.chargeRing.colorBlendFactor = 1
        }
    }

    private func autoTarget() -> Enemy? {
        var best: Enemy?
        var bestD: CGFloat = 470
        for e in enemies where e.active {
            let d = e.pos.dist(player.pos)
            if d < bestD && lineOfSight(player.pos, e.pos) {
                bestD = d
                best = e
            }
        }
        return best
    }

    func lineOfSight(_ a: CGPoint, _ b: CGPoint) -> Bool {
        let d = b - a
        let len = d.length
        let steps = Int(len / 14)
        guard steps > 0 else { return true }
        let n = d.normalized
        for i in 1..<steps {
            let p = a + n * (CGFloat(i) * 14)
            let (x, y) = level.tileCoord(p)
            if level.tile(x, y) == .wall || level.tile(x, y) == .door { return false }
        }
        return true
    }

    private func handleAttack(_ dt: TimeInterval) {
        let p = player!
        if attackPressed, let it = nearby {
            interact(it)
            suppressAttack = true
            return
        }
        if suppressAttack {
            if !attackHeld { suppressAttack = false }
            p.charge = 0
            return
        }
        let w = state.weapon
        if w.kind == .charge {
            if attackHeld {
                p.charge = min(w.chargeTime, p.charge + dt)
            } else if p.charge > 0 {
                let power = p.charge / w.chargeTime
                p.charge = 0
                if p.fireCD <= 0 && fire(w, power: power) { p.fireCD = w.interval }
            }
        } else if attackHeld && p.fireCD <= 0 {
            if fire(w, power: 1) { p.fireCD = w.interval * fireRateMod }
        }
    }

    var fireRateMod: Double { (state.has(.rapidFire) ? 0.85 : 1) * (player.frenzy > 0 ? 0.5 : 1) * (player.adrenaline > 0 ? 0.7 : 1) }

    func swapWeapon() {
        guard state.weapons.count > 1, !gameOver else { return }
        state.slot = 1 - state.slot
        player.setWeapon(state.weapon)
        player.charge = 0
        Audio.shared.play(.select)
        hud.toast(state.weapon.name, color: state.weapon.rarityColor, small: true)
    }

    // MARK: - Controller input

    private func applyPad(_ pad: Gamepad.Frame) {
        if pad.pressed.contains(.pause) { presentPause(); return }
        if joyTouch == nil { moveVec = pad.move }
        if !pad.attack { padHoldOff = false }
        if attackTouch == nil {
            let attack = pad.attack && !padHoldOff
            if attack && !attackHeld { attackPressed = true }
            attackHeld = attack
            hud.attackButton.setPressed(attack)
        }
        if pad.pressed.contains(.skill) { useSkill() }
        if pad.pressed.contains(.swap) { swapWeapon() }
    }

    // MARK: - Touch input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: hud)
            if let m = modal {
                m.tap(p)
                continue
            }
            if gameOver { continue }
            if hud.pauseHit(p) { presentPause(); continue }
            if hud.skillHit(p) { useSkill(); continue }
            if hud.swapHit(p) { swapWeapon(); continue }
            if p.x > 0 {
                if attackTouch == nil {
                    attackTouch = t
                    attackHeld = true
                    attackPressed = true
                    hud.attackButton.setPressed(true)
                }
                continue
            }
            if joyTouch == nil {
                joyTouch = t
                hud.joystick.begin(at: p)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches where t === joyTouch {
            moveVec = hud.joystick.move(to: t.location(in: hud))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { release(t) }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches { release(t) }
    }

    private func release(_ t: UITouch) {
        if t === joyTouch {
            joyTouch = nil
            moveVec = .zero
            hud.joystick.end()
        }
        if t === attackTouch {
            attackTouch = nil
            attackHeld = false
            hud.attackButton.setPressed(false)
        }
    }

    func clearInput() {
        joyTouch = nil
        attackTouch = nil
        attackHeld = false
        moveVec = .zero
        hud.joystick.end()
        hud.attackButton.setPressed(false)
    }
}
