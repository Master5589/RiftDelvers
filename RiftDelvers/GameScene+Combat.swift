import SpriteKit

extension GameScene {
    // MARK: - Player attacks

    @discardableResult
    func fire(_ w: WeaponDef, power: Double) -> Bool {
        if w.mech == .spinup && !spinReady(w) { return false }
        let need = player.frenzy > 0 ? 0 : w.energy
        if need > state.energy {
            if noEnergyCooldown <= 0 {
                noEnergyCooldown = 0.8
                Audio.shared.play(.error)
                hud.toast("Out of energy!", color: UIColor(hex: 0x4fa8ff), small: true)
                showTip("energy", state.weapons.count > 1 ? "Out of energy: grab blue orbs from foes, or swap to a weapon that costs none."
                        : "Out of energy: grab the blue orbs foes drop to refill it.", target: state.weapons.count > 1 ? .swap : nil)
            }
            return false
        }
        var cost = need
        if w.energyEvery > 1 {
            let rt = wrt
            rt.energyTick += 1
            if rt.energyTick % w.energyEvery != 0 { cost = 0 }
        }
        if cost > 0 && state.has(.thrift) && chance(0.25) { cost = 0 }
        state.energy -= cost
        if w.mech != .none {
            fireMech(w, power: power)
            return true
        }
        switch w.kind {
        case .gun, .charge: fireBullets(w, power: power)
        case .laser: fireLaser(w)
        case .melee: swingMelee(w)
        case .lightning: fireLightning(w)
        }
        return true
    }

    var muzzle: CGPoint {
        player.pos + player.weapon.position + CGPoint.polar(player.aim, player.weaponLength)
    }

    func scaledDamage(_ d: Int) -> Int {
        var x = Double(d)
        if state.has(.powerShot) { x *= 1.2 }
        x *= state.dailyRule.damageBoost
        if state.has(.bloodPact) && state.hp * 2 <= state.maxHP { x *= 1.3 }
        if player.frenzy > 0 { x *= 1.3 }
        return max(1, Int(x.rounded()))
    }

    func rollCrit(_ w: WeaponDef, forced: Bool) -> Bool {
        forced || Int.random(in: 0..<100) < state.crit + w.crit
    }

    func consumeForcedCrit() -> Bool {
        if player.critShots > 0 { player.critShots -= 1; return true }
        return false
    }

    func rollEffect(_ w: WeaponDef) -> StatusEffect {
        if w.effect != .none && chance(w.effectChance) { return w.effect }
        if state.has(.burnRounds) && chance(0.2) { return .burn }
        if state.has(.frostRounds) && chance(0.2) { return .freeze }
        if state.has(.thermalShock) && chance(0.3) { return chance(0.5) ? .burn : .freeze }
        return .none
    }

    /// Fires one volley of `w` (all pellets). `from` overrides the muzzle; `fx` adds flash, casing, recoil and sound.
    func fireBullets(_ w: WeaponDef, power: Double, from: CGPoint? = nil, fx: Bool = true) {
        let full = power >= 0.99
        var count = (w.kind == .charge && !full) ? 1 : w.count
        if state.has(.multishot) && w.kind == .gun { count += 1 }
        let spread = count > 1 ? max(w.spread, 0.16) : 0
        let origin = from ?? muzzle
        let forced = consumeForcedCrit()
        let base = w.kind == .charge ? max(1, Int((Double(w.damage) * (0.3 + 0.7 * power)).rounded())) : w.damage
        let size = state.has(.bigBullets) ? Int((Double(w.bulletSize) * 1.5).rounded()) : w.bulletSize
        for i in 0..<count {
            let off = count > 1 ? (CGFloat(i) / CGFloat(count - 1) - 0.5) * spread : 0
            let a = player.aim + off + rnd(-w.inaccuracy, w.inaccuracy + 0.0001)
            let crit = rollCrit(w, forced: forced)
            var dmg = scaledDamage(base)
            if crit { dmg *= 2 }
            let speed = w.kind == .charge ? w.speed * CGFloat(0.55 + 0.45 * power) : w.speed
            let col = crit ? 0xfff27a : w.color
            let b = makeBullet(at: origin, angle: a, speed: speed, damage: dmg, friendly: true, color: col, size: size)
            b.crit = crit
            b.color = w.color
            b.life = w.life
            b.pierce = (w.kind == .charge && !full ? 0 : w.pierce) + (state.has(.piercing) ? 1 : 0)
            b.bounce = w.bounce + (state.has(.ricochet) ? 1 : 0)
            b.explode = (w.kind == .charge && !full) ? 0 : w.explosion
            b.homing = w.homing
            b.knock = w.knock
            b.effect = rollEffect(w)
            if w.kind == .charge {
                b.orient = true
                if let t = WeaponFX.shot(w.shape, color: col, size: size) {
                    b.node.texture = t
                    b.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
                    if full { addTrail(b, color: col, length: 18) }
                } else {
                    b.node.xScale = 2.4
                }
                b.node.zRotation = a
            } else if w.boomerang {
                b.boomerang = true
                b.pierce = 99
                b.life = 3
                b.radius = 12
                b.node.texture = w.texture
                b.node.size = CGSize(width: w.texture.size().width * K.px, height: w.texture.size().height * K.px)
                b.node.children.forEach { $0.removeFromParent() }
                if w.curve != 0 {
                    b.curve = w.curve * wrt.curveSide
                    b.returnAt = 0.6
                }
            } else {
                if let t = WeaponFX.shot(w.shape, color: col, size: size) {
                    b.node.texture = t
                    b.node.size = CGSize(width: t.size().width * K.px, height: t.size().height * K.px)
                    b.orient = true
                    b.node.zRotation = a
                }
                if speed >= 450 && w.shape != .pellet {
                    addTrail(b, color: col, length: min(26, speed / 30))
                }
            }
        }
        if w.boomerang {
            if w.curve != 0 { wrt.curveSide = -wrt.curveSide }
            Audio.shared.play(.melee, volume: 0.6)
            return
        }
        if fx { muzzleFX(w, at: origin) }
    }

    /// Muzzle flash, light, casing, recoil and sound for a shot fired at `origin`.
    func muzzleFX(_ w: WeaponDef, at origin: CGPoint, recoil: CGFloat? = nil, sound: Bool = true) {
        if w.muzzleFlash {
            let firearm = w.icon.ejectsShells
            let tex = firearm ? WeaponFX.flash(lighten(w.color, 0.2)) : WeaponFX.sparkle(lighten(w.color, 0.25))
            let flash = pixelSprite(tex, scale: w.explosion > 0 || w.count > 3 ? 1.3 : 1)
            flash.anchorPoint = firearm ? CGPoint(x: 0.1, y: 0.5) : CGPoint(x: 0.5, y: 0.5)
            flash.position = origin
            flash.zRotation = player.aim
            flash.yScale *= chance(0.5) ? 1 : -1
            flash.zPosition = 210
            flash.run(.sequence([.wait(forDuration: 0.045), .removeFromParent()]))
            world.addChild(flash)
            let light = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: 64, height: 64))
            light.position = origin
            light.color = UIColor(hex: w.color)
            light.colorBlendFactor = 1
            light.blendMode = .add
            light.alpha = 0.45
            light.zPosition = 209
            light.run(.sequence([.fadeOut(withDuration: 0.08), .removeFromParent()]))
            world.addChild(light)
        }
        if w.icon.ejectsShells && wrt.casingCD <= 0 {
            wrt.casingCD = 0.09
            ejectShell(shotgun: w.count >= 4)
        }
        player.recoil = recoil ?? (w.explosion > 0 ? 7 : 4)
        if sound { Audio.shared.play(.shoot, volume: 0.7) }
    }

    func addTrail(_ b: Projectile, color: UInt32, length: CGFloat) {
        let t = SKSpriteNode(color: UIColor(hex: color, alpha: 0.45), size: CGSize(width: length, height: max(2, min(6, b.node.size.height * 0.5))))
        t.anchorPoint = CGPoint(x: 1, y: 0.5)
        t.position = CGPoint(x: -b.node.size.width * 0.3, y: 0)
        t.zPosition = -1
        t.blendMode = .add
        b.node.addChild(t)
        b.orient = true
        b.node.zRotation = b.vel.angle
    }

    private func ejectShell(shotgun: Bool) {
        let shell = pixelSprite(shotgun ? WeaponFX.shellCasing : WeaponFX.casing)
        let left = cos(player.aim) < 0
        shell.position = player.pos + CGPoint(x: 0, y: 2)
        shell.zPosition = player.node.zPosition - 0.02
        let dx: CGFloat = (left ? 1 : -1) * rnd(12, 22)
        let up = SKAction.moveBy(x: dx * 0.55, y: rnd(14, 20), duration: 0.15)
        up.timingMode = .easeOut
        let down = SKAction.moveBy(x: dx * 0.3, y: -rnd(18, 24), duration: 0.15)
        down.timingMode = .easeIn
        let hop = SKAction.sequence([.moveBy(x: dx * 0.12, y: 4, duration: 0.07), .moveBy(x: dx * 0.06, y: -4, duration: 0.07)])
        shell.run(.sequence([.group([.sequence([up, down, hop]), .rotate(byAngle: CGFloat.pi * 3 * (left ? -1 : 1), duration: 0.44)]),
                             .wait(forDuration: 0.5), .fadeOut(withDuration: 0.25), .removeFromParent()]))
        world.addChild(shell)
    }

    private func fireLightning(_ w: WeaponDef) {
        let start = muzzle
        let crit = rollCrit(w, forced: consumeForcedCrit())
        var dmg = scaledDamage(w.damage)
        if crit { dmg *= 2 }
        var hitIDs = Set<ObjectIdentifier>()
        var points = [start]
        var from = start
        var reach = w.range
        for _ in 0..<w.count {
            var best: Enemy?
            var bd = reach
            for e in enemies where e.active && !hitIDs.contains(ObjectIdentifier(e)) {
                let d = e.pos.dist(from)
                if d < bd && lineOfSight(from, e.pos) { bd = d; best = e }
            }
            guard let t = best else { break }
            hitIDs.insert(ObjectIdentifier(t))
            damageEnemy(t, dmg, crit: crit, effect: rollEffect(w), dir: (t.pos - from).normalized, knock: 30)
            points.append(t.pos)
            from = t.pos
            reach = 170
        }
        if points.count == 1 { points.append(start + CGPoint.polar(player.aim, 110)) }
        for i in 0..<(points.count - 1) {
            drawBolt(points[i], points[i + 1], color: w.color)
            burst(at: points[i + 1], color: UIColor(hex: w.color), count: 4, speed: 80, life: 0.25)
        }
        muzzleFX(w, at: start, recoil: 3, sound: false)
        shake(2)
        Audio.shared.play(.laser, volume: 0.7)
    }

    /// Jagged two-layer lightning bolt between two points.
    func drawBolt(_ a: CGPoint, _ b: CGPoint, color: UInt32, width: CGFloat = 7) {
        let path = boltPath(a, b)
        let glow = SKShapeNode(path: path)
        glow.strokeColor = UIColor(hex: color, alpha: 0.55)
        glow.lineWidth = width
        glow.blendMode = .add
        glow.isAntialiased = false
        glow.zPosition = 258
        let core = SKShapeNode(path: path)
        core.strokeColor = .white
        core.lineWidth = max(1, width * 0.3)
        core.isAntialiased = false
        glow.addChild(core)
        glow.run(.sequence([.wait(forDuration: 0.06), .fadeOut(withDuration: 0.12), .removeFromParent()]))
        world.addChild(glow)
    }

    private func boltPath(_ a: CGPoint, _ b: CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.move(to: a)
        let d = b - a
        let n = CGPoint(x: -d.y, y: d.x).normalized
        let segs = max(3, Int(d.length / 18))
        for i in 1..<segs {
            let t = CGFloat(i) / CGFloat(segs)
            path.addLine(to: a + d * t + n * rnd(-9, 9))
        }
        path.addLine(to: b)
        return path
    }

    /// Length of a straight ray from `start` along `dir` before it meets a wall (capped at `range`).
    func rayLength(from start: CGPoint, dir: CGPoint, range: CGFloat, hitCrates: Int = 0) -> CGFloat {
        var len: CGFloat = 0
        while len < range {
            let np = start + dir * (len + 8)
            let (tx, ty) = level.tileCoord(np)
            if level.solid(tx, ty) {
                if hitCrates > 0 && level.tile(tx, ty) == .crate { damageCrate(tx, ty, hitCrates) }
                break
            }
            len += 8
        }
        return len
    }

    /// Instant laser. `damage`/`width` override the weapon's values (charge beams scale them).
    func fireLaser(_ w: WeaponDef, damage: Int? = nil, width: CGFloat? = nil) {
        let start = muzzle
        let dir = CGPoint.polar(player.aim)
        let base = damage ?? w.damage
        let len = rayLength(from: start, dir: dir, range: w.range, hitCrates: base)
        let thick = width ?? max(10, w.beamWidth)
        let crit = rollCrit(w, forced: consumeForcedCrit())
        var dmg = scaledDamage(base)
        if crit { dmg *= 2 }
        for e in enemies where e.active {
            let rel = e.pos - start
            let t = max(0, min(len, rel.x * dir.x + rel.y * dir.y))
            if (start + dir * t).dist(e.pos) < e.radius + thick * 0.5 + 2 {
                damageEnemy(e, dmg, crit: crit, effect: rollEffect(w), dir: dir, knock: w.knock)
            }
        }
        drawBeamFlash(from: start, angle: player.aim, length: len, width: thick, color: w.color)
        burst(at: start + dir * len, color: UIColor(hex: w.color), count: 6, speed: 90)
        muzzleFX(w, at: start, recoil: thick > 14 ? 8 : 5, sound: false)
        shake(thick > 14 ? 5 : 2)
        Audio.shared.play(.laser, volume: 0.8)
    }

    /// A one-shot beam segment that flashes and thins out.
    func drawBeamFlash(from start: CGPoint, angle: CGFloat, length len: CGFloat, width: CGFloat, color: UInt32) {
        let beam = SKSpriteNode(color: UIColor(hex: color), size: CGSize(width: len, height: width))
        beam.anchorPoint = CGPoint(x: 0, y: 0.5)
        beam.position = start
        beam.zRotation = angle
        beam.zPosition = 260
        let glow = SKSpriteNode(color: UIColor(hex: color, alpha: 0.35), size: CGSize(width: len, height: width * 1.9))
        glow.anchorPoint = CGPoint(x: 0, y: 0.5)
        glow.blendMode = .add
        glow.zPosition = -1
        beam.addChild(glow)
        let core = SKSpriteNode(color: .white, size: CGSize(width: len, height: max(2, width * 0.4)))
        core.anchorPoint = CGPoint(x: 0, y: 0.5)
        beam.addChild(core)
        beam.run(.sequence([.group([.fadeOut(withDuration: 0.2), .scaleY(to: 0.15, duration: 0.2)]), .removeFromParent()]))
        world.addChild(beam)
    }

    private func swingMelee(_ w: WeaponDef) {
        let p = player!
        p.swing = 0.16
        p.swingSide = -p.swingSide
        let dir = p.aim
        let crit = rollCrit(w, forced: consumeForcedCrit())
        var dmg = scaledDamage(w.damage)
        if crit { dmg *= 2 }

        for e in enemies where e.active {
            let d = e.pos - p.pos
            if d.length < w.range + e.radius && angleDiff(d.angle, dir) < w.arc / 2 {
                damageEnemy(e, dmg, crit: crit, effect: rollEffect(w), dir: d.normalized, knock: w.knock)
            }
        }
        for b in projectiles where !b.friendly && !b.dead {
            let d = b.pos - p.pos
            if d.length < w.range + 8 && angleDiff(d.angle, dir) < w.arc / 2 {
                if state.has(.deflector) {
                    reflect(b, angle: d.angle)
                } else {
                    b.dead = true
                    burst(at: b.pos, color: .white, count: 3, speed: 60)
                }
            }
        }
        let (px, py) = level.tileCoord(p.pos)
        let tr = Int(ceil(w.range / K.tile))
        for ty in (py - tr)...(py + tr) {
            for tx in (px - tr)...(px + tr) where level.tile(tx, ty) == .crate {
                let d = level.center(tx, ty) - p.pos
                if d.length < w.range + 16 && angleDiff(d.angle, dir) < w.arc / 2 { damageCrate(tx, ty, dmg) }
            }
        }
        if w.explosion > 0 {
            explode(at: p.pos + CGPoint.polar(dir, w.range * 0.75), radius: w.explosion, damage: max(1, dmg / 2), friendly: true, color: 0xffd23a)
        }
        if w.wave {
            let b = makeBullet(at: p.pos + CGPoint.polar(dir, 20), angle: dir, speed: 430, damage: max(1, dmg / 2 + 1),
                               friendly: true, color: w.color, size: 5)
            b.node.texture = PixelArt.slash(color: w.color)
            b.node.size = CGSize(width: 46, height: 46)
            b.orient = true
            b.node.zRotation = dir
            b.isWave = true
            b.pierce = 99
            b.life = 0.42
            b.knock = 60
            b.effect = w.effect
        }
        let slash = SKSpriteNode(texture: PixelArt.slash(color: w.color == 0xffe066 ? 0xffffff : w.color))
        let s = w.range * 1.2
        slash.size = CGSize(width: s, height: s * min(1.6, max(0.8, w.arc / 1.6)))
        slash.anchorPoint = CGPoint(x: 0.15, y: 0.5)
        slash.position = p.pos
        slash.zRotation = dir
        slash.zPosition = 255
        slash.yScale = p.swingSide
        slash.run(.sequence([.group([.fadeOut(withDuration: 0.16), .scale(by: 1.1, duration: 0.16)]), .removeFromParent()]))
        world.addChild(slash)
        Audio.shared.play(.melee)
    }

    func reflect(_ b: Projectile, angle: CGFloat) {
        b.friendly = true
        b.vel = .polar(angle, max(300, b.vel.length * 2))
        b.damage = max(3, b.damage * 3)
        b.node.texture = PixelArt.bullet(radius: 3, color: 0x8fe8ff)
        b.life = 2
    }

    // MARK: - Projectiles

    /// Enemy shots come in three hot colours only, so "round and hot means dodge" holds in every realm
    /// and for colour-blind players (brightness and the outline carry it, not hue alone).
    static func hotColor(_ c: UInt32) -> UInt32 {
        let r = Double((c >> 16) & 0xff), g = Double((c >> 8) & 0xff), b = Double(c & 0xff)
        if r >= g && r >= b {
            if b > g + 60 { return 0xff5ad8 }    // pinks and magentas
            return g > b + 40 ? 0xff8a2a : 0xff3a5a   // oranges and yellows / reds
        }
        return 0xff5ad8                           // greens, blues, purples
    }

    @discardableResult
    func makeBullet(at p: CGPoint, angle: CGFloat, speed: CGFloat, damage: Int, friendly: Bool, color: UInt32, size: Int) -> Projectile {
        let color = friendly ? color : GameScene.hotColor(color)
        let tex = PixelArt.bullet(radius: size, color: color, outline: friendly ? nil : 0x1a0808)
        let b = Projectile(tex: tex, pos: p, vel: .polar(angle, friendly ? speed : speed * state.foeShotSpeed), damage: damage, friendly: friendly,
                           radius: CGFloat(size) * K.px * 0.85 + (friendly ? 0 : 1))
        b.life = friendly ? 1.3 : 7
        b.color = color
        b.node.zPosition = friendly ? 200 : 205
        let glow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: b.node.size.width * 2.6, height: b.node.size.height * 2.6))
        glow.color = UIColor(hex: color)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = friendly ? 0.25 : 0.5
        glow.zPosition = -2
        b.node.addChild(glow)
        world.addChild(b.node)
        projectiles.append(b)
        return b
    }

    @discardableResult
    func enemyBullet(_ from: CGPoint, _ angle: CGFloat, speed: CGFloat, color: UInt32, damage: Int = 1, size: Int = 3) -> Projectile {
        makeBullet(at: from, angle: angle, speed: speed, damage: damage, friendly: false, color: color, size: size)
    }

    func ring(_ from: CGPoint, count: Int, speed: CGFloat, color: UInt32, offset: CGFloat = 0, damage: Int = 1,
              gapAt: CGFloat? = nil, gapWidth: CGFloat = 0.45, size: Int = 3) {
        for i in 0..<count {
            let a = offset + CGFloat(i) / CGFloat(count) * .pi * 2
            if let g = gapAt, angleDiff(a, g) < gapWidth { continue }
            enemyBullet(from, a, speed: speed, color: color, damage: damage, size: size)
        }
    }

    func fan(_ from: CGPoint, angle: CGFloat, count: Int, spread: CGFloat, speed: CGFloat, color: UInt32, damage: Int = 1) {
        for i in 0..<count {
            let off = count > 1 ? (CGFloat(i) / CGFloat(count - 1) - 0.5) * spread : 0
            enemyBullet(from, angle + off, speed: speed, color: color, damage: damage)
        }
    }

    func updateProjectiles(_ dt: TimeInterval) {
        tickWeapons(dt)
        let ets = enemyTimeScale
        for b in projectiles where !b.dead {
            let sdt = b.friendly ? CGFloat(dt) : CGFloat(dt) * ets
            b.life -= Double(sdt)
            b.age += Double(sdt)
            if b.life <= 0 {
                b.dead = true
                detonate(b)
                continue
            }
            if b.style != .normal && updateSpecial(b, sdt) { continue }
            if b.splitCount > 0 && b.splitAt > 0 && b.age >= b.splitAt {
                b.dead = true
                splitShards(b)
                continue
            }
            if b.homing > 0 && b.age >= b.homingDelay { steer(b, sdt) }
            if b.boomerang {
                if b.age >= b.returnAt {
                    if !b.returning { b.returning = true; b.hit.removeAll() }
                    let to = player.pos - b.pos
                    if to.length < 20 || gameOver { b.dead = true; continue }
                    b.vel = to.normalized * max(460, b.vel.length)
                } else if b.curve != 0 {
                    b.vel = .polar(b.vel.angle + b.curve * sdt, b.vel.length)
                }
                b.node.zRotation += sdt * 20
            }

            let step = b.vel * sdt
            let n = max(1, Int(ceil(step.length / 9)))
            let sub = step * (1 / CGFloat(n))
            for _ in 0..<n where !b.dead {
                let np = b.pos + sub
                let (tx, ty) = level.tileCoord(np)
                if level.solid(tx, ty) && !(b.boomerang && b.returning) {
                    if b.boomerang {
                        b.age = max(b.age, b.returnAt)
                        break
                    }
                    let t = level.tile(tx, ty)
                    if t == .crate { damageCrate(tx, ty, b.damage) }
                    if b.style == .sticky || b.style == .javelin {
                        embed(b)
                        break
                    }
                    if b.bounce > 0 && t != .crate {
                        b.bounce -= 1
                        let hx = level.solidAt(CGPoint(x: np.x, y: b.pos.y))
                        let hy = level.solidAt(CGPoint(x: b.pos.x, y: np.y))
                        if hx { b.vel.x = -b.vel.x }
                        if hy || !hx { b.vel.y = -b.vel.y }
                        break
                    }
                    b.dead = true
                    if b.explode > 0 || b.splitCount > 0 || b.zone > 0 {
                        if b.splitCount > 0 { b.vel = b.vel * -1 }
                        detonate(b)
                    } else {
                        burst(at: b.pos, color: b.friendly ? UIColor(hex: lighten(b.color, 0.4), alpha: 0.9) : UIColor(hex: 0xff8a6a),
                              count: 3, speed: 50, life: 0.2)
                    }
                    break
                }
                b.pos = np
                collide(b)
            }
            b.node.position = b.pos
            if b.orient { b.node.zRotation = b.vel.angle }
        }
        projectiles.removeAll { b in
            if b.dead {
                b.node.removeFromParent()
                b.shadow?.removeFromParent()
                return true
            }
            return false
        }
    }

    /// Bullet-vs-enemy (friendly) or bullet-vs-player (hostile) contact test along the current position.
    func collide(_ b: Projectile) {
        if b.friendly {
            for e in enemies where e.active {
                let id = ObjectIdentifier(e)
                if b.hit.contains(id) { continue }
                if e.pos.dist(b.pos) < e.radius + b.radius {
                    if b.style == .sticky {
                        stick(b, to: e)
                        return
                    }
                    damageEnemy(e, b.damage, crit: b.crit, effect: b.effect, dir: b.vel.normalized, knock: b.knock)
                    if b.style == .normal && !b.isWave { hitSpark(at: b.pos, color: b.color) }
                    if b.explode > 0 && b.style != .javelin {
                        detonate(b)
                        b.dead = true
                        return
                    }
                    if b.splitCount > 0 && b.splitAt > 0 {
                        b.hit.insert(id)
                        splitShards(b)
                        b.dead = true
                        return
                    }
                    if b.style == .disc {
                        b.hit.insert(id)
                        if ricochet(b) { return }
                    }
                    if b.pierce > 0 {
                        b.pierce -= 1
                        b.hit.insert(id)
                    } else {
                        if b.zone > 0 { detonate(b) }
                        b.dead = true
                        return
                    }
                }
            }
            if b.isWave {
                for o in projectiles where !o.friendly && !o.dead && o.pos.dist(b.pos) < 26 { o.dead = true }
            }
        } else {
            let p = player!
            if p.aegis > 0 && b.pos.dist(p.pos) < 46 {
                if state.skillLevel > 1 && state.hero.skill == .aegis {
                    reflect(b, angle: (b.pos - p.pos).angle)
                } else {
                    b.dead = true
                    burst(at: b.pos, color: UIColor(hex: 0xf2c94c), count: 3, speed: 60, life: 0.2)
                }
                return
            }
            if !gameOver && b.pos.dist(p.pos) < p.radius + b.radius - 2 {
                if p.invuln <= 0 && p.dashTime <= 0 { b.dead = true }
                hurtPlayer(b.damage)
            }
        }
    }

    func steer(_ b: Projectile, _ dt: CGFloat) {
        var target: CGPoint?
        if b.friendly {
            var best: CGFloat = 360
            for e in enemies where e.active {
                let d = e.pos.dist(b.pos)
                if d < best { best = d; target = e.pos }
            }
        } else if !gameOver {
            target = player.pos
        }
        guard let t = target else { return }
        let cur = b.vel.angle
        let want = (t - b.pos).angle
        var diff = want - cur
        while diff > .pi { diff -= 2 * .pi }
        while diff < -.pi { diff += 2 * .pi }
        let turn = max(-b.homing * dt, min(b.homing * dt, diff))
        b.vel = .polar(cur + turn, b.vel.length)
    }

    // MARK: - Damage

    func damageEnemy(_ e: Enemy, _ dmg: Int, crit: Bool, effect: StatusEffect = .none, dir: CGPoint = .zero, knock: CGFloat = 0) {
        guard e.active else { return }
        let dmg = blessedDamage(e, dmg)
        if crit { freeze(0.02) }
        if e.freeze > 0 && state.has(.blizzard) && chance(0.2) { flingShard(from: e, damage: max(1, dmg / 2)) }
        e.hp -= dmg
        e.flash = 0.07
        enemyWasHit(e, dmg, crit: crit, dir: dir)
        if !e.isBoss && e.def.behavior != .stationary { e.vel = e.vel + dir * (knock * (e.elite ? 0.5 : 1)) }
        switch effect {
        case .burn: e.burn = 3
        case .freeze: e.freeze = 2.2
        case .poison: e.poison = 4
        case .none: break
        }
        if !wrt.mute {
            damageNumber(dmg, at: e.pos, crit: crit)
            Audio.shared.play(.hit, volume: 0.5)
        }
        if e.hp <= 0 { killEnemy(e) }
    }

    /// Blizzard: a shard of ice from a chilled foe to the nearest other foe.
    private func flingShard(from e: Enemy, damage: Int) {
        guard let t = enemies.filter({ $0.active && $0 !== e }).min(by: { $0.pos.dist(e.pos) < $1.pos.dist(e.pos) }),
              t.pos.dist(e.pos) < 260 else { return }
        let a = (t.pos - e.pos).angle
        let b = makeBullet(at: e.pos + .polar(a, e.radius + 8), angle: a, speed: 520, damage: damage, friendly: true, color: 0xc0f0ff, size: 3)
        b.effect = .freeze
    }

    /// Blessings that hit harder depending on the foe's state.
    private func blessedDamage(_ e: Enemy, _ dmg: Int) -> Int {
        var x = Double(dmg)
        if e.burn > 0 && state.has(.kindling) { x *= 1.3 }
        if e.freeze > 0 && state.has(.shatter) { x *= 1.3 }
        if e.burn > 0 && e.freeze > 0 && state.has(.thermalShock) { x *= 2 }
        return max(dmg, Int(x.rounded()))
    }

    func hurtPlayer(_ amount: Int) {
        let p = player!
        guard !gameOver, !Debug.god, p.invuln <= 0, p.dashTime <= 0, p.aegis <= 0 else { return }
        if heroAbsorbsHit(amount) { return }
        var dmg = amount
        let absorbed = min(state.armor, dmg)
        state.armor -= absorbed
        dmg -= absorbed
        state.hp -= dmg
        p.invuln = 0.9
        p.sinceHit = 0
        p.flash = 0.1
        currentRoom?.tookDamage = true
        encounter?.tookDamage = true
        freeze(0.06, shake: 8)
        Haptics.hit()
        Audio.shared.play(.hurt)
        hud.flashDamage(armorOnly: dmg == 0)
        if state.has(.coldSnap) {
            for e in enemies where e.active && e.pos.dist(p.pos) < 150 { e.freeze = 2.2 }
            burst(at: p.pos, color: UIColor(hex: 0x7ad8ff), count: 14, speed: 180)
        }
        if state.has(.adrenaline) { p.adrenaline = 3 }
        playerWasHurt(amount, toHP: dmg)
        if state.hp <= 0 {
            state.hp = 0
            playerDied()
        }
    }

    func explode(at pt: CGPoint, radius: CGFloat, damage: Int, friendly: Bool, color: UInt32) {
        let disc = pixelSprite(PixelArt.disc(radius: 16, color: color, alpha: 0.85))
        disc.position = pt
        disc.zPosition = 240
        let target = radius * 2 / disc.size.width
        disc.setScale(target * 0.3)
        disc.run(.sequence([.group([.scale(to: target, duration: 0.12), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
        world.addChild(disc)
        let ringNode = pixelSprite(PixelArt.ring(radius: 16, thickness: 2, color: 0xffffff))
        ringNode.position = pt
        ringNode.zPosition = 241
        ringNode.setScale(target * 0.4)
        ringNode.run(.sequence([.group([.scale(to: target * 1.1, duration: 0.18), .fadeOut(withDuration: 0.25)]), .removeFromParent()]))
        world.addChild(ringNode)
        burst(at: pt, color: UIColor(hex: color), count: 12, speed: radius * 2.4, size: 5, life: 0.4)

        if friendly {
            for e in enemies where e.active && e.pos.dist(pt) < radius + e.radius {
                damageEnemy(e, damage, crit: false, dir: (e.pos - pt).normalized, knock: 140)
            }
            let (cx, cy) = level.tileCoord(pt)
            let tr = Int(ceil(radius / K.tile))
            for ty in (cy - tr)...(cy + tr) {
                for tx in (cx - tr)...(cx + tr) where level.tile(tx, ty) == .crate && level.center(tx, ty).dist(pt) < radius + 16 {
                    damageCrate(tx, ty, damage)
                }
            }
        } else if player.pos.dist(pt) < radius + player.radius {
            hurtPlayer(damage)
        }
        shake(friendly ? 5 : 7)
        Audio.shared.play(.explode, volume: 0.8)
    }
}

extension GameScene {
    /// Called once at the end of didMove: weapon systems hook in here.
    func setupWeaponExtras() {}
    /// Called every frame (not while a modal is open), after updatePickups.
    func updateWeaponExtras(_ dt: TimeInterval) {}
}
