import SpriteKit

/// Per-scene state for weapon mechanics (bursts, spin-up, beams, orbit ring, pooled damage numbers).
final class WeaponRuntime {
    static var shared: WeaponRuntime?

    struct Pooled {
        weak var enemy: Enemy?
        var at: CGPoint
        var amount: Int
        var crit: Bool
        var timer: TimeInterval
    }

    weak var scene: GameScene?
    var spin = 0.0
    var sinceShot: TimeInterval = 10
    var energyTick = 0
    var pending: [(t: TimeInterval, w: WeaponDef)] = []
    var dualSide: CGFloat = 1
    var whipSide: CGFloat = 1
    var curveSide: CGFloat = 1
    var orbitBase: CGFloat = 0
    var beam: SKNode?
    var beamLive: TimeInterval = 0
    var beamWeapon = ""
    var beamClock: TimeInterval = 0
    var flameCount = 0
    var casingCD: TimeInterval = 0     // throttles casing ejection on very fast guns
    var mute = false
    var pool: [ObjectIdentifier: Pooled] = [:]
}

extension GameScene {
    var wrt: WeaponRuntime {
        if let r = WeaponRuntime.shared, r.scene === self { return r }
        let r = WeaponRuntime()
        r.scene = self
        WeaponRuntime.shared = r
        return r
    }

    // MARK: - Dispatch

    func fireMech(_ w: WeaponDef, power: Double) {
        switch w.mech {
        case .none: fireBullets(w, power: power)
        case .burst:
            fireBullets(w, power: 1)
            if w.burst > 1 { for i in 1..<w.burst { wrt.pending.append((t: Double(i) * w.burstGap, w: w)) } }
        case .spinup:
            wrt.sinceShot = 0
            fireBullets(w, power: 1)
            player.recoil = 2 + CGFloat(wrt.spin) * 2
        case .dual: fireDual(w)
        case .beam: beamTick(w)
        case .flame: fireFlame(w)
        case .lob: fireLob(w)
        case .mine: dropMine(w)
        case .sticky: fireSticky(w)
        case .disc: fireDiscs(w)
        case .bubble: fireBubble(w)
        case .orbit: fireOrbit(w)
        case .javelin: throwJavelin(w, power: power)
        case .thrust: thrust(w)
        case .whip: lash(w)
        case .cloud: fireGlob(w)
        case .tesla: fireTesla(w)
        case .rocket: fireRockets(w)
        case .split: fireSlug(w)
        case .chargeBeam: chargeBeam(w, power: power)
        case .prism: firePrism(w)
        case .vortex: fireVortex(w)
        case .smite: smite(w)
        }
    }

    /// Spin-up weapons only shoot once enough time has passed for the current spin level.
    func spinReady(_ w: WeaponDef) -> Bool {
        let rt = wrt
        let mult = 1 + (w.spinSlow - 1) * (1 - rt.spin)
        return rt.sinceShot >= w.interval * mult * fireRateMod - 0.001
    }

    /// Per-frame upkeep, called from updateProjectiles.
    func tickWeapons(_ dt: TimeInterval) {
        let rt = wrt
        let w = state.weapon
        let holding = attackHeld && !suppressAttack && !gameOver
        rt.sinceShot += dt
        rt.casingCD -= dt
        weaponLabTick(dt)
        if w.mech == .spinup && holding {
            rt.spin = min(1, rt.spin + dt / max(0.1, w.spinTime))
        } else {
            rt.spin = max(0, rt.spin - dt * 1.6)
        }
        if w.mech == .spinup {
            player.weapon.color = UIColor(hex: 0xff7a3a)
            player.weapon.colorBlendFactor = CGFloat(rt.spin) * 0.3
        } else if player.weapon.colorBlendFactor > 0 {
            player.weapon.colorBlendFactor = 0
        }
        if !rt.pending.isEmpty {
            for i in rt.pending.indices { rt.pending[i].t -= dt }
            let due = rt.pending.filter { $0.t <= 0 }
            rt.pending.removeAll { $0.t <= 0 }
            for p in due where !gameOver && p.w.id == w.id { fireBullets(p.w, power: 1) }
        }
        updateBeam(dt, holding: holding)
        rt.orbitBase += CGFloat(dt) * 3.4
        let orbs = projectiles.filter { $0.style == .orbit && !$0.dead }
        for (i, o) in orbs.enumerated() {
            let a = rt.orbitBase + CGFloat(i) / CGFloat(orbs.count) * .pi * 2
            let target = player.pos + CGPoint(x: 0, y: 4) + CGPoint.polar(a, 40)
            o.pos = o.pos + (target - o.pos) * CGFloat(min(1, dt * 14))
        }
        if !rt.pool.isEmpty {
            for (id, var p) in rt.pool {
                p.timer -= dt
                if let e = p.enemy { p.at = e.pos }
                if p.timer <= 0 {
                    damageNumber(p.amount, at: p.at, crit: p.crit)
                    Audio.shared.play(.hit, volume: 0.3)
                    rt.pool[id] = nil
                } else {
                    rt.pool[id] = p
                }
            }
        }
        // The test bot never lets go of the trigger; release charge weapons for it once they are full.
        if Debug.autoplay && w.kind == .charge && player.charge >= w.chargeTime && player.fireCD <= 0 {
            player.charge = 0
            if fire(w, power: 1) { player.fireCD = w.interval }
        }
        // The bot also paths through crates without attacking; break the one it is pushing against.
        if Debug.autoplay && !gameOver && player.fireCD <= 0 && !enemies.contains(where: { $0.active }) {
            let (tx, ty) = level.tileCoord(player.pos + CGPoint.polar(player.aim, 22))
            if level.tile(tx, ty) == .crate {
                if fire(w, power: 1) { player.fireCD = w.interval * fireRateMod }
                damageCrate(tx, ty, scaledDamage(w.damage))
            }
        }
    }

    /// Damage that ticks rapidly (beams, flames, clouds): numbers are pooled per enemy.
    func tickDamage(_ e: Enemy, _ dmg: Int, crit: Bool = false, effect: StatusEffect = .none, dir: CGPoint = .zero, knock: CGFloat = 0) {
        let rt = wrt
        rt.mute = true
        damageEnemy(e, dmg, crit: crit, effect: effect, dir: dir, knock: knock)
        rt.mute = false
        let id = ObjectIdentifier(e)
        var p = rt.pool[id] ?? WeaponRuntime.Pooled(enemy: e, at: e.pos, amount: 0, crit: false, timer: 0.3)
        p.amount += dmg
        p.crit = p.crit || crit
        rt.pool[id] = p
    }

    @discardableResult
    func addShot(_ b: Projectile, z: CGFloat = 200) -> Projectile {
        b.node.zPosition = z
        world.addChild(b.node)
        projectiles.append(b)
        return b
    }

    func hitSpark(at p: CGPoint, color: UInt32, big: Bool = false) {
        let s = pixelSprite(WeaponFX.sparkle(lighten(color, 0.5)), scale: big ? 1.5 : 0.9)
        s.position = p
        s.zPosition = 252
        s.zRotation = chance(0.5) ? 0 : .pi / 4
        s.run(.sequence([.wait(forDuration: 0.04), .fadeOut(withDuration: 0.06), .removeFromParent()]))
        world.addChild(s)
    }

    private func critDamage(_ w: WeaponDef, _ base: Int? = nil, forced: Bool = true) -> (Int, Bool) {
        let crit = rollCrit(w, forced: forced ? consumeForcedCrit() : false)
        var dmg = scaledDamage(base ?? w.damage)
        if crit { dmg *= 2 }
        return (dmg, crit)
    }

    private func nearestEnemy(to p: CGPoint, within r: CGFloat, excluding: Set<ObjectIdentifier> = [], los: Bool = true) -> Enemy? {
        var best: Enemy?
        var bd = r
        for e in enemies where e.active && !excluding.contains(ObjectIdentifier(e)) {
            let d = e.pos.dist(p)
            if d < bd && (!los || lineOfSight(p, e.pos)) { bd = d; best = e }
        }
        return best
    }

    private func lerpColor(_ a: UInt32, _ b: UInt32, _ t: CGFloat) -> UIColor {
        let t = max(0, min(1, t))
        func ch(_ c: UInt32, _ s: UInt32) -> CGFloat { CGFloat((c >> s) & 0xFF) / 255 }
        return UIColor(red: ch(a, 16) + (ch(b, 16) - ch(a, 16)) * t, green: ch(a, 8) + (ch(b, 8) - ch(a, 8)) * t,
                       blue: ch(a, 0) + (ch(b, 0) - ch(a, 0)) * t, alpha: 1)
    }

    /// Moves `b` by its velocity, stopping (and returning true) at walls.
    @discardableResult
    private func slide(_ b: Projectile, _ dt: CGFloat, bounce: Bool = false) -> Bool {
        let np = b.pos + b.vel * dt
        if level.solidAt(np) {
            if bounce {
                let hx = level.solidAt(CGPoint(x: np.x, y: b.pos.y))
                let hy = level.solidAt(CGPoint(x: b.pos.x, y: np.y))
                if hx { b.vel.x = -b.vel.x * 0.7 }
                if hy || !hx { b.vel.y = -b.vel.y * 0.7 }
            } else {
                b.vel = .zero
            }
            return true
        }
        b.pos = np
        return false
    }

    // MARK: - Special projectile update

    /// Returns true when the projectile was fully handled this frame (skips default flight + collision).
    func updateSpecial(_ b: Projectile, _ dt: CGFloat) -> Bool {
        switch b.style {
        case .normal: return false
        case .flame: updateFlame(b, dt)
        case .lob: updateLob(b, dt)
        case .mine: updateMine(b, dt)
        case .bubble: updateBubble(b, dt)
        case .orbit: updateOrb(b, dt)
        case .cloud: updateCloud(b, dt)
        case .vortex: updateVortex(b, dt)
        case .sticky:
            guard b.armed else { return false }
            if let e = b.stuckTo, !e.dead { b.pos = e.pos + b.offset }
            b.fuse -= Double(dt)
            let blink = b.fuse < 0.35 ? 22.0 : 10.0
            b.node.colorBlendFactor = Int(b.fuse * blink) % 2 == 0 ? 0.7 : 0
            if b.fuse <= 0 { b.dead = true; detonate(b) }
        case .disc:
            b.node.zRotation -= dt * 24
            return false
        case .tesla:
            teslaZap(b, dt)
            return false
        case .rocket:
            let speed = min(b.topSpeed, b.vel.length + 1500 * dt)
            b.vel = b.vel.normalized * speed
            b.tick -= Double(dt)
            if b.tick <= 0 {
                b.tick = 0.03
                let puff = pixelSprite(PixelArt.disc(radius: 2, color: 0xc8c0cc, alpha: 0.7))
                puff.position = b.pos - b.vel.normalized * 9
                puff.zPosition = 199
                puff.run(.sequence([.group([.scale(to: 2.4, duration: 0.4), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
                world.addChild(puff)
            }
            return false
        case .javelin:
            if b.armed {
                b.node.alpha = CGFloat(min(1, b.life / 0.3))
                return true
            }
            if b.explode > 0 {
                b.tick -= Double(dt)
                if b.tick <= 0 {
                    b.tick = 0.025
                    let s = pixelSprite(PixelArt.disc(radius: 2, color: chance(0.5) ? b.color : 0xfff27a))
                    s.position = b.pos - b.vel.normalized * 18 + CGPoint(x: rnd(-3, 3), y: rnd(-3, 3))
                    s.zPosition = 199
                    s.run(.sequence([.group([.scale(to: 0.2, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
                    world.addChild(s)
                }
            }
            return false
        }
        b.node.position = b.pos
        return true
    }

    /// Wall impact for projectiles that stick instead of breaking.
    func embed(_ b: Projectile) {
        b.vel = .zero
        b.armed = true
        burst(at: b.pos, color: UIColor(hex: lighten(b.color, 0.3)), count: 4, speed: 60, life: 0.25)
        if b.style == .sticky {
            b.fuse = b.fuseTime
            b.life = b.fuseTime + 1
        } else {
            b.life = 0.9
            shake(2)
            if b.explode > 0 {
                detonate(b)
                b.explode = 0
            }
        }
    }

    /// Death payloads: explosion, cloud, bomblets / shards.
    func detonate(_ b: Projectile) {
        switch b.style {
        case .cloud, .orbit, .flame: return
        case .bubble: popBubble(b); return
        case .tesla:
            burst(at: b.pos, color: UIColor(hex: b.color), count: 8, speed: 90, life: 0.3)
            return
        case .vortex:
            explode(at: b.pos, radius: b.explode, damage: b.damage * 3, friendly: true, color: b.color)
            return
        default: break
        }
        if b.explode > 0 {
            explode(at: b.pos, radius: b.explode, damage: b.damage, friendly: b.friendly,
                    color: b.style == .normal ? 0xffa53a : b.color)
            if b.effect != .none && b.friendly {
                for e in enemies where e.active && e.pos.dist(b.pos) < b.explode + e.radius {
                    switch b.effect {
                    case .burn: e.burn = 3
                    case .freeze: e.freeze = 2.2
                    case .poison: e.poison = 4
                    case .none: break
                    }
                }
            }
        }
        if b.zone > 0 {
            spawnCloud(at: b.pos, radius: b.zone, damage: b.damage, life: b.zoneLife, color: b.color, effect: b.effect)
        }
        if b.splitCount > 0 {
            if b.style == .normal { splitShards(b) } else { spawnBomblets(b) }
        }
    }

    // MARK: - Dual / burst helpers

    private func fireDual(_ w: WeaponDef) {
        let rt = wrt
        rt.dualSide = -rt.dualSide
        let flip: CGFloat = cos(player.aim) < 0 ? -1 : 1
        let up = CGPoint.polar(player.aim + .pi / 2, flip)
        let back = rt.dualSide > 0
        let o = muzzle + up * (back ? 5 : -1) + CGPoint.polar(player.aim, back ? 0 : -5)
        fireBullets(w, power: 1, from: o)
        player.recoil = back ? 5 : 3
    }

    // MARK: - Beam (held)

    private func beamTick(_ w: WeaponDef) {
        let rt = wrt
        let start = muzzle
        let dir = CGPoint.polar(player.aim)
        let len = rayLength(from: start, dir: dir, range: w.range, hitCrates: w.damage)
        let (dmg, crit) = critDamage(w, forced: false)
        for e in enemies where e.active {
            let rel = e.pos - start
            let t = max(0, min(len, rel.x * dir.x + rel.y * dir.y))
            if (start + dir * t).dist(e.pos) < e.radius + w.beamWidth * 0.5 + 2 {
                tickDamage(e, dmg, crit: crit, effect: rollEffect(w), dir: dir, knock: w.knock)
            }
        }
        rt.beamLive = w.interval * fireRateMod + 0.08
        rt.beamWeapon = w.id
        if rt.beam == nil { rt.beam = makeBeamNode(w) }
        if chance(0.5) {
            burst(at: start + dir * len, color: UIColor(hex: lighten(w.color, 0.3)), count: 1, speed: 110, size: 3, life: 0.25)
        }
        rt.flameCount += 1
        if rt.flameCount % 3 == 0 { Audio.shared.play(.laser, volume: 0.22) }
        player.recoil = 1.5
    }

    private func makeBeamNode(_ w: WeaponDef) -> SKNode {
        let n = SKNode()
        n.zPosition = 260
        let glow = SKSpriteNode(color: UIColor(hex: w.color, alpha: 0.32), size: CGSize(width: 1, height: w.beamWidth * 2.2))
        glow.anchorPoint = CGPoint(x: 0, y: 0.5)
        glow.blendMode = .add
        glow.name = "glow"
        n.addChild(glow)
        let body = SKSpriteNode(color: UIColor(hex: w.color), size: CGSize(width: 1, height: w.beamWidth))
        body.anchorPoint = CGPoint(x: 0, y: 0.5)
        body.name = "body"
        n.addChild(body)
        let core = SKSpriteNode(color: UIColor(hex: lighten(w.color, 0.75)), size: CGSize(width: 1, height: max(2, w.beamWidth * 0.4)))
        core.anchorPoint = CGPoint(x: 0, y: 0.5)
        core.name = "core"
        n.addChild(core)
        for name in ["head", "tail"] {
            let f = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: w.beamWidth * 4, height: w.beamWidth * 4))
            f.color = UIColor(hex: w.color)
            f.colorBlendFactor = 1
            f.blendMode = .add
            f.name = name
            n.addChild(f)
        }
        let spark = pixelSprite(WeaponFX.sparkle(lighten(w.color, 0.4)), scale: max(1, w.beamWidth / 7))
        spark.name = "spark"
        n.addChild(spark)
        world.addChild(n)
        return n
    }

    private func updateBeam(_ dt: TimeInterval, holding: Bool) {
        let rt = wrt
        guard let n = rt.beam else { return }
        let w = state.weapon
        rt.beamLive -= dt
        rt.beamClock += dt
        if rt.beamLive > 0 && holding && w.id == rt.beamWeapon && !gameOver {
            let start = muzzle
            let dir = CGPoint.polar(player.aim)
            let len = rayLength(from: start, dir: dir, range: w.range)
            n.position = start
            n.zRotation = player.aim
            let wob = CGFloat(0.85 + 0.15 * sin(rt.beamClock * 42))
            for name in ["glow", "body", "core"] {
                if let s = n.childNode(withName: name) as? SKSpriteNode {
                    s.size.width = len
                    s.yScale = wob
                }
            }
            n.childNode(withName: "head")?.position = CGPoint(x: len, y: 0)
            n.childNode(withName: "tail")?.setScale(0.6 + 0.1 * wob)
            if let s = n.childNode(withName: "spark") {
                s.position = CGPoint(x: len, y: 0)
                s.zRotation += CGFloat(dt) * 9
            }
        } else {
            rt.beam = nil
            n.run(.sequence([.group([.fadeOut(withDuration: 0.1), .scaleY(to: 0.2, duration: 0.1)]), .removeFromParent()]))
        }
    }

    // MARK: - Flame

    private func fireFlame(_ w: WeaponDef) {
        let rt = wrt
        let origin = muzzle
        let (dmg, crit) = critDamage(w, forced: false)
        let n = max(2, w.count)
        let r = w.bulletSize >= 5 ? 5 : 4
        for _ in 0..<n {
            let a = player.aim + rnd(-w.spread, w.spread)
            let b = Projectile(tex: PixelArt.disc(radius: r, color: 0xffffff), pos: origin + CGPoint.polar(a, 4),
                               vel: .polar(a, w.speed * rnd(0.8, 1.15)), damage: dmg, friendly: true, radius: 6)
            b.style = .flame
            b.life = w.life * Double(rnd(0.8, 1.1))
            b.maxLife = b.life
            b.knock = w.knock
            b.crit = crit
            b.effect = w.effect
            b.effectChance = w.effectChance
            b.color = w.color
            b.node.color = UIColor(hex: lighten(w.color, 0.65))
            b.node.colorBlendFactor = 1
            b.node.setScale(0.45)
            b.node.zRotation = rnd(0, 3)
            addShot(b, z: 201)
        }
        rt.flameCount += 1
        if rt.flameCount % 4 == 0 { Audio.shared.play(.shoot, volume: 0.22) }
        if rt.flameCount % 2 == 0 {
            let light = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 56, height: 56))
            light.position = origin
            light.color = UIColor(hex: w.color)
            light.colorBlendFactor = 1
            light.blendMode = .add
            light.alpha = 0.4
            light.zPosition = 209
            light.run(.sequence([.fadeOut(withDuration: 0.1), .removeFromParent()]))
            world.addChild(light)
        }
        player.recoil = 1.5
    }

    private func updateFlame(_ b: Projectile, _ dt: CGFloat) {
        let t = CGFloat(1 - b.life / b.maxLife)
        b.vel = b.vel * CGFloat(pow(0.18, Double(dt)))
        let np = b.pos + b.vel * dt
        if slide(b, dt), !b.bounced {
            b.bounced = true
            let (tx, ty) = level.tileCoord(np)
            if level.tile(tx, ty) == .crate { damageCrate(tx, ty, b.damage) }
        }
        b.radius = 6 + 12 * t
        for e in enemies where e.active && !b.hit.contains(ObjectIdentifier(e)) && e.pos.dist(b.pos) < e.radius + b.radius {
            b.hit.insert(ObjectIdentifier(e))
            let eff: StatusEffect = b.effect != .none && chance(b.effectChance) ? b.effect : .none
            tickDamage(e, b.damage, crit: b.crit, effect: eff, dir: b.vel.normalized, knock: b.knock)
        }
        b.node.setScale(0.45 + 1.5 * t)
        let hot = lighten(b.color, 0.65)
        if t < 0.3 {
            b.node.color = lerpColor(hot, b.color, t / 0.3)
        } else if t < 0.65 {
            b.node.color = lerpColor(b.color, 0xc8402a, (t - 0.3) / 0.35)
        } else {
            b.node.color = lerpColor(0xc8402a, 0x3a3440, (t - 0.65) / 0.35)
        }
        b.node.alpha = t < 0.6 ? 0.95 : max(0, 0.95 * (1 - (t - 0.6) / 0.4))
        b.node.zPosition = t < 0.65 ? 201 : 199
    }

    // MARK: - Lobbed shells

    private func lobShell(from origin: CGPoint, to target: CGPoint, speed: CGFloat, tex: SKTexture) -> Projectile {
        let b = Projectile(tex: tex, pos: origin, vel: .zero, damage: 1, friendly: true, radius: 6)
        b.style = .lob
        b.start = origin
        b.target = target
        let d = (target - origin).length
        b.flight = Double(max(0.3, d / max(80, speed)))
        b.height = 24 + d * 0.18
        b.life = b.flight + 6
        let sh = pixelSprite(PixelArt.shadow)
        sh.position = origin
        sh.zPosition = 6
        world.addChild(sh)
        b.shadow = sh
        return b
    }

    private func fireLob(_ w: WeaponDef) {
        let origin = muzzle
        var dist: CGFloat = 190
        if let e = nearestEnemy(to: player.pos, within: 470), angleDiff((e.pos - player.pos).angle, player.aim) < 0.6 {
            dist = e.pos.dist(player.pos)
        }
        dist = max(70, min(360, dist))
        let target = player.pos + CGPoint.polar(player.aim + rnd(-0.04, 0.04), dist)
        let tex = w.zone > 0 ? WeaponFX.goo(w.color) : (w.splitCount > 0 ? WeaponFX.shot(.shell, color: w.color, size: 4)! : WeaponFX.goo(w.color))
        let b = lobShell(from: origin, to: target, speed: w.speed, tex: tex)
        let (dmg, crit) = critDamage(w)
        b.damage = dmg
        b.crit = crit
        b.explode = w.explosion
        b.splitCount = w.splitCount
        b.zone = w.zone
        b.zoneLife = w.life
        b.fuseTime = w.fuse
        b.effect = w.effect
        b.color = w.color
        addShot(b, z: 215)
        muzzleFX(w, at: origin, recoil: 6)
    }

    private func updateLob(_ b: Projectile, _ dt: CGFloat) {
        if b.armed {
            b.fuse -= Double(dt)
            b.node.color = .white
            b.node.colorBlendFactor = Int(b.fuse * 14) % 2 == 0 ? 0.75 : 0
            b.node.position = b.pos
            if b.fuse <= 0 { b.dead = true; detonate(b) }
            return
        }
        let t = CGFloat(min(1, b.age / b.flight))
        let ground = b.start + (b.target - b.start) * t
        if level.solidAt(ground) {
            b.start = b.pos
            b.target = b.pos
        } else {
            b.pos = ground
        }
        let z = 4 * b.height * t * (1 - t)
        b.node.position = b.pos + CGPoint(x: 0, y: z)
        b.node.zRotation += dt * 9
        b.shadow?.position = b.pos + CGPoint(x: 0, y: -4)
        b.shadow?.setScale(1 - 0.35 * sin(t * .pi))
        if t >= 1 {
            if b.fuseTime > 0 && !b.bounced {
                b.bounced = true
                let dir = (b.target - b.start).normalized
                b.start = b.pos
                b.target = b.pos + dir * 22
                b.age = 0
                b.flight = 0.2
                b.height = 7
                burst(at: b.pos, color: UIColor(white: 0.8, alpha: 0.7), count: 3, speed: 40, life: 0.2)
            } else if b.fuseTime > 0 {
                b.armed = true
                b.fuse = b.fuseTime
                b.node.zRotation = 0
                b.node.zPosition = entityZ(b.pos.y)
            } else {
                b.dead = true
                detonate(b)
            }
        }
    }

    private func spawnBomblets(_ b: Projectile) {
        let n = b.splitCount
        for i in 0..<n {
            let a = CGFloat(i) / CGFloat(n) * .pi * 2 + rnd(-0.3, 0.3)
            var target = b.pos + CGPoint.polar(a, rnd(36, 70))
            if level.solidAt(target) { target = b.pos + CGPoint.polar(a, 18) }
            let s = lobShell(from: b.pos, to: target, speed: 200, tex: WeaponFX.goo(b.color))
            s.flight = Double(rnd(0.28, 0.4))
            s.height = 20
            s.damage = max(1, b.damage / 2)
            s.explode = max(24, b.explode * 0.5)
            s.effect = b.effect
            s.color = b.color
            s.node.setScale(0.7)
            s.shadow?.setScale(0.6)
            addShot(s, z: 215)
        }
    }

    // MARK: - Mines and sticky bombs

    private func dropMine(_ w: WeaponDef) {
        let mines = projectiles.filter { $0.style == .mine && !$0.dead }
        if mines.count >= w.maxActive, let old = mines.first {
            old.dead = true
            detonate(old)
        }
        let (dmg, crit) = critDamage(w)
        let b = Projectile(tex: WeaponFX.mine(w.color), pos: muzzle, vel: .polar(player.aim, 220), damage: dmg, friendly: true, radius: 8)
        b.style = .mine
        b.crit = crit
        b.life = 24
        b.explode = w.explosion
        b.splitCount = w.splitCount
        b.color = w.color
        let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 26, height: 26))
        glow.color = UIColor(hex: w.color)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0
        glow.name = "glow"
        b.node.addChild(glow)
        addShot(b, z: 14)
        player.recoil = 3
        Audio.shared.play(.select, volume: 0.5)
    }

    private func updateMine(_ b: Projectile, _ dt: CGFloat) {
        b.vel = b.vel * CGFloat(pow(0.004, Double(dt)))
        slide(b, dt, bounce: true)
        if !b.armed {
            if b.age > 0.45 { b.armed = true }
        } else if b.fuse > 0 {
            b.fuse -= Double(dt)
            if b.fuse <= 0 { b.dead = true; detonate(b); return }
        } else {
            for e in enemies where e.active && e.pos.dist(b.pos) < 30 + e.radius {
                b.fuse = 0.12
                break
            }
        }
        if let g = b.node.childNode(withName: "glow") {
            g.alpha = b.armed ? (b.fuse > 0 ? 1 : (Int(b.age * 2.5) % 2 == 0 ? 0.7 : 0.15)) : 0
        }
    }

    private func fireSticky(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let b = makeBullet(at: origin, angle: player.aim + rnd(-w.inaccuracy, w.inaccuracy + 0.0001), speed: w.speed,
                           damage: dmg, friendly: true, color: w.color, size: 3)
        let t = WeaponFX.goo(w.color)
        b.node.texture = t
        b.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
        b.node.color = .white
        b.style = .sticky
        b.crit = crit
        b.explode = w.explosion
        b.fuseTime = w.fuse
        b.life = 2.5
        b.color = w.color
        muzzleFX(w, at: origin, recoil: 5)
    }

    func stick(_ b: Projectile, to e: Enemy) {
        b.stuckTo = e
        b.offset = (b.pos - e.pos) * 0.6
        b.vel = .zero
        b.armed = true
        b.fuse = b.fuseTime
        b.life = b.fuseTime + 1
        damageEnemy(e, max(1, b.damage / 4), crit: false, dir: .zero, knock: 0)
        burst(at: b.pos, color: UIColor(hex: b.color), count: 4, speed: 50, life: 0.25)
    }

    // MARK: - Discs

    private func fireDiscs(_ w: WeaponDef) {
        let origin = muzzle
        let n = w.count
        for i in 0..<n {
            let off = n > 1 ? (CGFloat(i) / CGFloat(n - 1) - 0.5) * w.spread : 0
            let (dmg, crit) = critDamage(w, forced: i == 0)
            let b = makeBullet(at: origin, angle: player.aim + off, speed: w.speed, damage: dmg, friendly: true, color: w.color, size: 4)
            b.node.children.forEach { $0.removeFromParent() }
            let t = w.texture
            b.node.texture = t
            b.node.size = CGSize(width: t.size().width * K.px * 0.8, height: t.size().height * K.px * 0.8)
            b.style = .disc
            b.crit = crit
            b.bounce = w.bounce
            b.life = 2.6
            b.radius = 10
            b.knock = w.knock
            b.effect = rollEffect(w)
            b.color = w.color
        }
        player.recoil = 3
        Audio.shared.play(.melee, volume: 0.6)
    }

    /// Redirects a disc to the nearest enemy it has not hit yet. Returns false when none is in reach.
    func ricochet(_ b: Projectile) -> Bool {
        guard b.bounce > 0, let next = nearestEnemy(to: b.pos, within: 280, excluding: b.hit) else { return false }
        b.bounce -= 1
        b.vel = (next.pos - b.pos).normalized * max(380, b.vel.length)
        hitSpark(at: b.pos, color: b.color, big: true)
        return true
    }

    // MARK: - Bubbles

    private func fireBubble(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let r = w.bulletSize
        let b = Projectile(tex: WeaponFX.bubble(radius: r, color: w.color), pos: origin + CGPoint.polar(player.aim, 8),
                           vel: .polar(player.aim + rnd(-0.12, 0.12), w.speed * rnd(0.9, 1.1)), damage: dmg, friendly: true,
                           radius: CGFloat(r) * K.px * 0.85)
        b.style = .bubble
        b.crit = crit
        b.life = w.life
        b.maxLife = w.life
        b.knock = w.knock
        b.color = w.color
        b.effect = rollEffect(w)
        b.node.setScale(0.3)
        addShot(b, z: 203)
        player.recoil = 3
        Audio.shared.play(.select, volume: 0.35)
    }

    private func updateBubble(_ b: Projectile, _ dt: CGFloat) {
        b.vel = b.vel * CGFloat(pow(0.4, Double(dt)))
        slide(b, dt, bounce: true)
        let s = CGFloat(min(1, b.age / 0.15))
        let wob = CGFloat(sin(b.age * 9)) * 0.07
        b.node.xScale = s * (1 + wob)
        b.node.yScale = s * (1 - wob)
        for (id, t) in b.cooldowns { b.cooldowns[id] = t - Double(dt) }
        for e in enemies where e.active && e.pos.dist(b.pos) < e.radius + b.radius * s {
            let id = ObjectIdentifier(e)
            if (b.cooldowns[id] ?? 0) > 0 { continue }
            b.cooldowns[id] = 0.35
            tickDamage(e, b.damage, crit: b.crit, effect: b.effect, dir: b.vel.normalized, knock: b.knock)
        }
        for o in projectiles where !o.friendly && !o.dead && o.pos.dist(b.pos) < b.radius * s + 3 {
            o.dead = true
            b.life -= 0.25
            burst(at: o.pos, color: UIColor(hex: lighten(b.color, 0.5)), count: 3, speed: 50, life: 0.2)
        }
        if b.life < 0.2 { b.node.alpha = CGFloat(max(0, b.life / 0.2)) }
    }

    private func popBubble(_ b: Projectile) {
        let ring = pixelSprite(PixelArt.ring(radius: 12, thickness: 1, color: lighten(b.color, 0.4)))
        ring.position = b.pos
        ring.zPosition = 250
        ring.setScale(b.radius / 24)
        ring.run(.sequence([.group([.scale(to: b.radius / 12, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()]))
        world.addChild(ring)
        burst(at: b.pos, color: UIColor(hex: lighten(b.color, 0.3)), count: 7, speed: 120, size: 3, life: 0.3)
        for e in enemies where e.active && e.pos.dist(b.pos) < b.radius + 12 + e.radius {
            damageEnemy(e, b.damage, crit: b.crit, dir: (e.pos - b.pos).normalized, knock: 80)
        }
        Audio.shared.play(.hit, volume: 0.3)
    }

    // MARK: - Orbit

    private func fireOrbit(_ w: WeaponDef) {
        let orbs = projectiles.filter { $0.style == .orbit && !$0.dead }
        if orbs.count >= w.maxActive, let o = orbs.first {
            o.style = .normal
            o.vel = .polar(player.aim, w.speed)
            o.pierce = 1
            o.life = 1.2
            o.hit.removeAll()
            addTrail(o, color: w.color, length: 16)
            Audio.shared.play(.shoot, volume: 0.5)
            player.recoil = 4
            return
        }
        let (dmg, crit) = critDamage(w)
        let star = w.icon == .haloRing
        let tex = star ? WeaponFX.shot(.star, color: w.color, size: 3)! : PixelArt.bullet(radius: 4, color: w.color)
        let b = Projectile(tex: tex, pos: player.pos, vel: .zero, damage: dmg, friendly: true, radius: 8)
        b.style = .orbit
        b.crit = crit
        b.life = 12
        b.knock = 60
        b.color = w.color
        b.effect = rollEffect(w)
        if star { b.node.setScale(1.4) }
        let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 30, height: 30))
        glow.color = UIColor(hex: w.color)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.5
        glow.zPosition = -1
        b.node.addChild(glow)
        addShot(b, z: 206)
        Audio.shared.play(.select, volume: 0.4)
    }

    private func updateOrb(_ b: Projectile, _ dt: CGFloat) {
        b.node.zRotation += dt * 8
        for (id, t) in b.cooldowns { b.cooldowns[id] = t - Double(dt) }
        for e in enemies where e.active && e.pos.dist(b.pos) < e.radius + b.radius {
            let id = ObjectIdentifier(e)
            if (b.cooldowns[id] ?? 0) > 0 { continue }
            b.cooldowns[id] = 0.45
            damageEnemy(e, b.damage, crit: b.crit, effect: b.effect, dir: (e.pos - player.pos).normalized, knock: b.knock)
            hitSpark(at: b.pos, color: b.color)
        }
        for o in projectiles where !o.friendly && !o.dead && o.pos.dist(b.pos) < b.radius + 4 {
            o.dead = true
            burst(at: o.pos, color: UIColor(hex: b.color), count: 3, speed: 60, life: 0.2)
        }
        if b.life < 1 { b.node.alpha = Int(b.life * 10) % 2 == 0 ? 0.4 : 1 }
    }

    // MARK: - Javelin

    private func throwJavelin(_ w: WeaponDef, power: Double) {
        let full = power >= 0.99
        let (dmg, crit) = critDamage(w, max(1, Int((Double(w.damage) * (0.35 + 0.65 * power)).rounded())))
        let t = w.texture
        let b = Projectile(tex: t, pos: muzzle - CGPoint.polar(player.aim, 14), vel: .polar(player.aim, w.speed * CGFloat(0.55 + 0.45 * power)),
                           damage: dmg, friendly: true, radius: 9)
        b.style = .javelin
        b.orient = true
        b.node.zRotation = player.aim
        b.pierce = 99
        b.crit = crit
        b.knock = w.knock
        b.life = full ? 1.2 : 0.7
        b.explode = full ? w.explosion : 0
        b.effect = rollEffect(w)
        b.color = w.color
        addShot(b, z: 202)
        player.recoil = -10
        Audio.shared.play(.melee)
    }

    // MARK: - Spear thrust

    private func thrust(_ w: WeaponDef) {
        let p = player!
        let dir = CGPoint.polar(p.aim)
        let start = p.pos
        let len = w.range
        let half = max(10, w.beamWidth) / 2
        let (dmg, crit) = critDamage(w)
        let inRect: (CGPoint, CGFloat) -> (Bool, CGFloat) = { pt, r in
            let rel = pt - start
            let t = rel.x * dir.x + rel.y * dir.y
            let perp = abs(rel.x * dir.y - rel.y * dir.x)
            return (t > -6 && t < len + r && perp < half + r, t)
        }
        for e in enemies where e.active {
            let (inside, t) = inRect(e.pos, e.radius)
            guard inside else { continue }
            let tip = t > len * 0.66
            damageEnemy(e, tip ? dmg * 3 / 2 : dmg, crit: crit || tip, effect: rollEffect(w), dir: dir, knock: w.knock * (tip ? 1.3 : 1))
            if tip { hitSpark(at: e.pos, color: w.color, big: true) }
        }
        for b in projectiles where !b.friendly && !b.dead && inRect(b.pos, 6).0 {
            if state.has(.deflector) { reflect(b, angle: p.aim) } else {
                b.dead = true
                burst(at: b.pos, color: .white, count: 3, speed: 60)
            }
        }
        let (px, py) = level.tileCoord(start + dir * (len * 0.6))
        for ty in (py - 2)...(py + 2) {
            for tx in (px - 2)...(px + 2) where level.tile(tx, ty) == .crate && inRect(level.center(tx, ty), 14).0 {
                damageCrate(tx, ty, dmg)
            }
        }
        let streak = SKSpriteNode(color: UIColor(hex: w.color, alpha: 0.85), size: CGSize(width: len - 12, height: max(3, half * 0.6)))
        streak.anchorPoint = CGPoint(x: 0, y: 0.5)
        streak.position = start + dir * 12
        streak.zRotation = p.aim
        streak.zPosition = 254
        streak.blendMode = .add
        streak.xScale = 0.3
        streak.run(.sequence([.scaleX(to: 1, duration: 0.05), .group([.fadeOut(withDuration: 0.12), .scaleY(to: 0.2, duration: 0.12)]),
                              .removeFromParent()]))
        world.addChild(streak)
        let tipFx = pixelSprite(WeaponFX.sparkle(lighten(w.color, 0.4)), scale: 1.3)
        tipFx.position = start + dir * len
        tipFx.zPosition = 255
        tipFx.run(.sequence([.wait(forDuration: 0.05), .fadeOut(withDuration: 0.1), .removeFromParent()]))
        world.addChild(tipFx)
        _ = level.move(&p.pos, radius: p.radius, by: dir * 5)
        p.recoil = -min(20, len * 0.18)
        if w.wave {
            let b = makeBullet(at: start + dir * len * 0.5, angle: p.aim, speed: 640, damage: max(1, dmg / 2), friendly: true, color: w.color, size: 3)
            if let t = WeaponFX.shot(.tracer, color: w.color, size: 3) {
                b.node.texture = t
                b.node.size = CGSize(width: t.size().width * K.px * 1.6, height: t.size().height * K.px * 1.2)
            }
            b.orient = true
            b.node.zRotation = p.aim
            b.pierce = 99
            b.life = 0.4
            b.effect = w.effect
            b.color = w.color
            addTrail(b, color: w.color, length: 22)
        }
        Audio.shared.play(.melee, volume: 0.8)
    }

    // MARK: - Whip / chain

    private func lash(_ w: WeaponDef) {
        let p = player!
        let rt = wrt
        rt.whipSide = -rt.whipSide
        let dir = CGPoint.polar(p.aim)
        let perp = CGPoint.polar(p.aim + .pi / 2)
        let start = p.pos + dir * 10
        let len = w.range
        let n = 16
        var pts: [CGPoint] = []
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n)
            let lateral = sin(t * .pi) * len * 0.2 * rt.whipSide * (1 - t * 0.35)
            pts.append(start + dir * (len * t) + perp * lateral)
        }
        func segDist(_ q: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
            let ab = b - a
            let l2 = max(0.001, ab.x * ab.x + ab.y * ab.y)
            let t = max(0, min(1, ((q.x - a.x) * ab.x + (q.y - a.y) * ab.y) / l2))
            return (a + ab * t).dist(q)
        }
        let (dmg, crit) = critDamage(w)
        let pull = w.knock < 0
        for e in enemies where e.active {
            var hitIndex = -1
            for i in 0..<n where segDist(e.pos, pts[i], pts[i + 1]) < 8 + e.radius { hitIndex = i; break }
            guard hitIndex >= 0 else { continue }
            let tip = hitIndex >= n * 3 / 4
            let kdir = pull ? (p.pos - e.pos).normalized : (e.pos - p.pos).normalized
            damageEnemy(e, tip ? dmg * 8 / 5 : dmg, crit: crit || tip, effect: rollEffect(w), dir: kdir, knock: abs(w.knock) * (tip ? 1.2 : 1))
            if tip { hitSpark(at: e.pos, color: w.color, big: true) }
        }
        for b in projectiles where !b.friendly && !b.dead {
            for i in 0..<n where segDist(b.pos, pts[i], pts[i + 1]) < 7 {
                if state.has(.deflector) { reflect(b, angle: (b.pos - p.pos).angle) } else {
                    b.dead = true
                    burst(at: b.pos, color: .white, count: 2, speed: 50)
                }
                break
            }
        }
        var crates = Set<Int>()
        for q in pts {
            let (tx, ty) = level.tileCoord(q)
            if level.tile(tx, ty) == .crate && crates.insert(level.idx(tx, ty)).inserted { damageCrate(tx, ty, dmg) }
        }
        let dark = darken(w.color, 0.35)
        for i in 1...n {
            let size: CGFloat = i == n ? 6 : (pull ? 5 : 4)
            let link = SKSpriteNode(color: UIColor(hex: i % 2 == 0 ? w.color : dark), size: CGSize(width: size, height: size))
            link.position = pts[i]
            link.zRotation = p.aim
            link.zPosition = 254
            link.alpha = 0
            let appear = Double(i) * 0.007
            link.run(.sequence([.wait(forDuration: appear), .fadeIn(withDuration: 0),
                                .wait(forDuration: 0.06 + Double(n - i) * 0.004), .fadeOut(withDuration: 0.08), .removeFromParent()]))
            world.addChild(link)
            if w.wave && i % 4 == 0 {
                let s = pixelSprite(WeaponFX.sparkle(lighten(w.color, 0.3)))
                s.position = pts[i] + CGPoint(x: rnd(-4, 4), y: rnd(-4, 4))
                s.zPosition = 255
                s.alpha = 0
                s.run(.sequence([.wait(forDuration: appear), .fadeIn(withDuration: 0), .group([.moveBy(x: 0, y: 10, duration: 0.3),
                                 .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
                world.addChild(s)
            }
        }
        let crack = pixelSprite(WeaponFX.sparkle(0xffffff), scale: 1.4)
        crack.position = pts[n]
        crack.zPosition = 256
        crack.alpha = 0
        crack.run(.sequence([.wait(forDuration: Double(n) * 0.007), .fadeIn(withDuration: 0), .fadeOut(withDuration: 0.12), .removeFromParent()]))
        world.addChild(crack)
        p.recoil = -6
        Audio.shared.play(.melee, volume: 0.8)
    }

    // MARK: - Poison glob & clouds

    private func fireGlob(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let b = makeBullet(at: origin, angle: player.aim + rnd(-w.inaccuracy, w.inaccuracy + 0.0001), speed: w.speed,
                           damage: dmg, friendly: true, color: w.color, size: w.bulletSize)
        let t = WeaponFX.goo(w.color)
        b.node.texture = t
        b.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
        b.crit = crit
        b.life = w.life
        b.zone = w.zone
        b.zoneLife = 3.5
        b.effect = w.effect
        b.color = w.color
        muzzleFX(w, at: origin, recoil: 3)
    }

    func spawnCloud(at p: CGPoint, radius: CGFloat, damage: Int, life: TimeInterval, color: UInt32, effect: StatusEffect) {
        let c = Projectile(tex: PixelArt.disc(radius: 12, color: color, alpha: 0.16), pos: p, vel: .zero, damage: damage, friendly: true, radius: radius)
        c.style = .cloud
        c.life = life
        c.maxLife = life
        c.effect = effect
        c.color = color
        c.node.size = CGSize(width: radius * 2, height: radius * 1.6)
        let puffs = 5
        for i in 0..<puffs {
            let a = CGFloat(i) / CGFloat(puffs) * .pi * 2 + rnd(-0.3, 0.3)
            let puff = pixelSprite(PixelArt.disc(radius: 6, color: lighten(color, Double(i % 2) * 0.25), alpha: 0.32), scale: radius / 24)
            puff.position = CGPoint.polar(a, radius * 0.42) * 1 + CGPoint(x: 0, y: 0)
            puff.position.y *= 0.8
            let drift = CGPoint.polar(a + 1.6, 4)
            puff.run(.repeatForever(.sequence([.group([.moveBy(x: drift.x, y: drift.y, duration: 0.9), .scale(by: 1.12, duration: 0.9)]),
                                               .group([.moveBy(x: -drift.x, y: -drift.y, duration: 0.9), .scale(by: 1 / 1.12, duration: 0.9)])])))
            c.node.addChild(puff)
        }
        c.node.alpha = 0
        c.node.run(.fadeIn(withDuration: 0.2))
        addShot(c, z: 230)
        Audio.shared.play(.explode, volume: 0.3)
    }

    private func updateCloud(_ c: Projectile, _ dt: CGFloat) {
        c.tick -= Double(dt)
        if c.tick <= 0 {
            c.tick = 0.45
            for e in enemies where e.active && e.pos.dist(c.pos) < c.radius + e.radius * 0.5 {
                tickDamage(e, c.damage, effect: c.effect, dir: .zero, knock: 0)
            }
            if chance(0.6) {
                let bub = pixelSprite(PixelArt.ring(radius: 2, thickness: 1, color: lighten(c.color, 0.3)))
                bub.position = c.pos + CGPoint(x: rnd(-c.radius * 0.6, c.radius * 0.6), y: rnd(-c.radius * 0.4, c.radius * 0.3))
                bub.zPosition = 231
                bub.run(.sequence([.group([.moveBy(x: 0, y: 12, duration: 0.5), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
                world.addChild(bub)
            }
        }
        if c.life < 0.6 { c.node.alpha = CGFloat(max(0, c.life / 0.6)) }
    }

    // MARK: - Tesla orb

    private func fireTesla(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let b = makeBullet(at: origin, angle: player.aim, speed: w.speed, damage: dmg, friendly: true, color: w.color, size: 4)
        b.style = .tesla
        b.crit = crit
        b.life = w.life
        b.zone = w.zone
        b.zaps = w.count
        b.pierce = 99
        b.tick = 0.1
        b.color = w.color
        let ring = pixelSprite(PixelArt.ring(radius: 7, thickness: 1, color: lighten(w.color, 0.4)))
        ring.alpha = 0.8
        ring.run(.repeatForever(.sequence([.scale(to: 1.25, duration: 0.12), .scale(to: 0.9, duration: 0.12)])))
        b.node.addChild(ring)
        muzzleFX(w, at: origin, recoil: 4, sound: false)
        Audio.shared.play(.laser, volume: 0.5)
    }

    private func teslaZap(_ b: Projectile, _ dt: CGFloat) {
        b.tick -= Double(dt)
        guard b.tick <= 0 else { return }
        b.tick = 0.28
        var used = Set<ObjectIdentifier>()
        for _ in 0..<max(1, b.zaps) {
            guard let e = nearestEnemy(to: b.pos, within: b.zone, excluding: used) else { break }
            used.insert(ObjectIdentifier(e))
            drawBolt(b.pos, e.pos, color: b.color, width: 4)
            damageEnemy(e, b.damage, crit: b.crit, dir: (e.pos - b.pos).normalized, knock: 12)
        }
        if !used.isEmpty { Audio.shared.play(.laser, volume: 0.25) }
    }

    // MARK: - Rockets

    private func fireRockets(_ w: WeaponDef) {
        let origin = muzzle
        let n = w.count + (state.has(.multishot) ? 1 : 0)
        for i in 0..<n {
            let off = n > 1 ? (CGFloat(i) / CGFloat(n - 1) - 0.5) * max(0.3, w.spread) : 0
            let (dmg, crit) = critDamage(w, forced: i == 0)
            let b = makeBullet(at: origin, angle: player.aim + off + rnd(-0.04, 0.04), speed: 150, damage: dmg, friendly: true,
                               color: w.color, size: 3)
            let t = WeaponFX.rocket(w.color)
            let big: CGFloat = w.bulletSize >= 5 ? 1.5 : 1
            b.node.texture = t
            b.node.size = CGSize(width: t.size().width * K.px * big, height: t.size().height * K.px * big)
            b.style = .rocket
            b.orient = true
            b.node.zRotation = b.vel.angle
            b.crit = crit
            b.explode = w.explosion
            b.homing = w.homing
            b.homingDelay = 0.15
            b.topSpeed = w.speed
            b.life = w.life
            b.color = w.color
            b.radius = 6 * big
        }
        muzzleFX(w, at: origin, recoil: 7)
    }

    // MARK: - Split slug

    private func fireSlug(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let b = makeBullet(at: origin, angle: player.aim + rnd(-w.inaccuracy, w.inaccuracy + 0.0001), speed: w.speed,
                           damage: dmg, friendly: true, color: w.color, size: w.bulletSize)
        if let t = WeaponFX.shot(.shell, color: w.color, size: 4) {
            b.node.texture = t
            b.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
        }
        b.crit = crit
        b.splitCount = w.splitCount
        b.splitAt = 0.16
        b.life = 1.0
        b.knock = w.knock
        b.color = w.color
        muzzleFX(w, at: origin, recoil: 6)
    }

    func splitShards(_ b: Projectile) {
        let n = b.splitCount
        b.splitCount = 0
        guard n > 0 else { return }
        let base = b.vel.angle
        for i in 0..<n {
            let a = base + (n > 1 ? (CGFloat(i) / CGFloat(n - 1) - 0.5) * 0.9 : 0) + rnd(-0.05, 0.05)
            let s = makeBullet(at: b.pos, angle: a, speed: rnd(480, 600), damage: max(1, b.damage * 2 / 3), friendly: true,
                               color: lighten(b.color, 0.2), size: 2)
            if let t = WeaponFX.shot(.tracer, color: lighten(b.color, 0.2), size: 2) {
                s.node.texture = t
                s.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
            }
            s.orient = true
            s.life = 0.35
            s.hit = b.hit
            s.knock = 40
            s.crit = b.crit
        }
        burst(at: b.pos, color: UIColor(hex: lighten(b.color, 0.4)), count: 5, speed: 90, life: 0.2)
        Audio.shared.play(.hit, volume: 0.4)
    }

    // MARK: - Charged beam / prism

    private func chargeBeam(_ w: WeaponDef, power: Double) {
        let p = max(0.15, power)
        let dmg = max(1, Int((Double(w.damage) * (0.25 + 0.75 * p)).rounded()))
        fireLaser(w, damage: dmg, width: w.beamWidth * CGFloat(0.3 + 0.7 * p))
        if power >= 0.99 {
            shake(6)
            let ring = pixelSprite(PixelArt.ring(radius: 12, thickness: 2, color: lighten(w.color, 0.4)))
            ring.position = muzzle
            ring.zPosition = 261
            ring.run(.sequence([.group([.scale(to: 2.4, duration: 0.2), .fadeOut(withDuration: 0.2)]), .removeFromParent()]))
            world.addChild(ring)
        }
    }

    private func firePrism(_ w: WeaponDef) {
        var cur = muzzle
        var dir = CGPoint.polar(player.aim)
        var remaining = w.range
        var bounces = w.bounce
        var segs: [(CGPoint, CGPoint)] = []
        while remaining > 1 {
            var len: CGFloat = 0
            var wall = false
            var crate = false
            var flipX = false, flipY = false
            while len < remaining {
                let np = cur + dir * (len + 6)
                let (tx, ty) = level.tileCoord(np)
                if level.solid(tx, ty) {
                    wall = true
                    if level.tile(tx, ty) == .crate { crate = true; damageCrate(tx, ty, w.damage) }
                    let prev = cur + dir * len
                    flipX = level.solidAt(CGPoint(x: np.x, y: prev.y))
                    flipY = level.solidAt(CGPoint(x: prev.x, y: np.y))
                    break
                }
                len += 6
            }
            let end = cur + dir * len
            if len > 0 { segs.append((cur, end)) }
            remaining -= max(len, 6)
            guard wall, !crate, bounces > 0 else { break }
            bounces -= 1
            if flipX { dir.x = -dir.x }
            if flipY || !flipX { dir.y = -dir.y }
            cur = end
        }
        let (dmg, crit) = critDamage(w)
        var hitIDs = Set<ObjectIdentifier>()
        for e in enemies where e.active {
            for (a, b) in segs {
                let ab = b - a
                let l2 = max(0.001, ab.x * ab.x + ab.y * ab.y)
                let t = max(0, min(1, ((e.pos.x - a.x) * ab.x + (e.pos.y - a.y) * ab.y) / l2))
                if (a + ab * t).dist(e.pos) < e.radius + 6 {
                    if hitIDs.insert(ObjectIdentifier(e)).inserted {
                        damageEnemy(e, dmg, crit: crit, effect: rollEffect(w), dir: ab.normalized, knock: w.knock)
                    }
                    break
                }
            }
        }
        let hues: [UInt32] = [w.color, 0x8affff, 0xfff27a, 0x9aff8a]
        for (i, s) in segs.enumerated() {
            let d = s.1 - s.0
            drawBeamFlash(from: s.0, angle: d.angle, length: d.length, width: 8, color: hues[i % hues.count])
            if i > 0 { hitSpark(at: s.0, color: hues[i % hues.count], big: true) }
        }
        if let last = segs.last { burst(at: last.1, color: UIColor(hex: w.color), count: 5, speed: 80) }
        muzzleFX(w, at: muzzle, recoil: 5, sound: false)
        shake(2)
        Audio.shared.play(.laser, volume: 0.8)
    }

    // MARK: - Vortex

    private func fireVortex(_ w: WeaponDef) {
        let origin = muzzle
        let (dmg, crit) = critDamage(w)
        let b = Projectile(tex: PixelArt.bullet(radius: 5, color: 0x1a1030, outline: w.color), pos: origin,
                           vel: .polar(player.aim, w.speed), damage: dmg, friendly: true, radius: 10)
        b.style = .vortex
        b.crit = crit
        b.life = w.life
        b.zone = w.zone
        b.explode = w.explosion
        b.color = w.color
        for (i, r) in [9, 14].enumerated() {
            let ring = pixelSprite(PixelArt.ring(radius: r, thickness: 1, color: i == 0 ? lighten(w.color, 0.3) : w.color))
            ring.alpha = i == 0 ? 0.9 : 0.55
            ring.yScale = 0.8
            ring.zPosition = -1
            ring.run(.repeatForever(.rotate(byAngle: i == 0 ? 6 : -4, duration: 1)))
            b.node.addChild(ring)
        }
        let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 70, height: 70))
        glow.color = UIColor(hex: w.color)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0.45
        glow.zPosition = -2
        b.node.addChild(glow)
        addShot(b, z: 205)
        muzzleFX(w, at: origin, recoil: 8)
    }

    private func updateVortex(_ b: Projectile, _ dt: CGFloat) {
        b.vel = b.vel * CGFloat(pow(0.15, Double(dt)))
        slide(b, dt)
        for e in enemies where e.active && !e.isBoss && e.def.behavior != .stationary {
            let d = b.pos - e.pos
            let dist = d.length
            guard dist < b.zone, dist > 6 else { continue }
            let pull = (170 * (1 - dist / b.zone) + 50) * dt
            _ = level.move(&e.pos, radius: e.radius, by: d.normalized * min(dist - 4, pull))
        }
        b.tick -= Double(dt)
        if b.tick <= 0 {
            b.tick = 0.3
            for e in enemies where e.active && e.pos.dist(b.pos) < b.zone * 0.55 + e.radius {
                tickDamage(e, b.damage, crit: b.crit)
            }
        }
        for o in projectiles where !o.friendly && !o.dead && o.pos.dist(b.pos) < 26 { o.dead = true }
        if Int(b.age * 60) % 3 == 0 {
            let a = rnd(0, .pi * 2)
            let s = SKSpriteNode(color: UIColor(hex: chance(0.5) ? b.color : lighten(b.color, 0.5)), size: CGSize(width: 3, height: 3))
            s.position = b.pos + CGPoint.polar(a, b.zone * rnd(0.6, 0.95))
            s.zPosition = 204
            let mv = SKAction.move(to: b.pos, duration: 0.4)
            mv.timingMode = .easeIn
            s.run(.sequence([.group([mv, .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
            world.addChild(s)
        }
        b.node.setScale(1 + 0.08 * CGFloat(sin(b.age * 14)))
    }

    // MARK: - Smite

    private func smite(_ w: WeaponDef) {
        let (dmg, crit) = critDamage(w)
        var pool = enemies.filter { $0.active && $0.pos.dist(player.pos) < w.range && lineOfSight(player.pos, $0.pos) }
        pool.sort { $0.pos.dist(player.pos) < $1.pos.dist(player.pos) }
        var spots = pool.prefix(w.count).map { $0.pos }
        if spots.isEmpty { spots = [player.pos + CGPoint.polar(player.aim, 120)] }
        for (i, pt) in spots.enumerated() {
            let top = pt + CGPoint(x: rnd(-26, 26), y: 300)
            drawBolt(top, pt, color: w.color, width: 9)
            let flash = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: w.explosion * 3, height: w.explosion * 3))
            flash.position = pt
            flash.color = UIColor(hex: w.color)
            flash.colorBlendFactor = 1
            flash.blendMode = .add
            flash.zPosition = 245
            flash.run(.sequence([.fadeOut(withDuration: 0.25), .removeFromParent()]))
            world.addChild(flash)
            let ring = pixelSprite(PixelArt.ring(radius: 12, thickness: 1, color: lighten(w.color, 0.4)))
            ring.position = pt
            ring.yScale = 0.6
            ring.zPosition = 246
            ring.run(.sequence([.group([.scale(to: w.explosion / 10, duration: 0.2), .fadeOut(withDuration: 0.25)]), .removeFromParent()]))
            world.addChild(ring)
            burst(at: pt, color: UIColor(hex: w.color), count: 6, speed: 120, life: 0.3)
            if i < pool.count {
                let e = pool[i]
                damageEnemy(e, dmg, crit: crit, effect: rollEffect(w), dir: .zero, knock: 0)
                for o in enemies where o.active && o !== e && o.pos.dist(pt) < w.explosion + o.radius {
                    damageEnemy(o, max(1, dmg / 2), crit: false, dir: (o.pos - pt).normalized, knock: 60)
                }
            }
        }
        muzzleFX(w, at: muzzle, recoil: 4, sound: false)
        shake(4)
        Audio.shared.play(.laser, volume: 0.9)
        Audio.shared.play(.explode, volume: 0.4)
    }
}
