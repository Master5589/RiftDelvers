import SpriteKit

extension GameScene {
    /// Hook: called after a regular (non-boss) enemy dies and its loot has dropped.
    func enemyDied(_ e: Enemy) {
        guard let childID = e.def.splitInto, !gameOver else { return }
        let n = e.def.splitCount + (e.elite ? 1 : 0)
        let child = Enemies.get(childID)
        for i in 0..<n {
            let a = CGFloat(i) / CGFloat(n) * .pi * 2 + rnd(0, 1)
            var p = e.pos + CGPoint.polar(a, 8)
            if level.collides(p, child.radius) { p = e.pos }
            let c = spawnEnemy(child, at: p, room: e.room, elite: false)
            c.spawnTimer = 0.2
            c.node.alpha = 0.7
            c.vel = .polar(a, 260)
            c.attackTimer = 1.2
        }
        pulse(at: e.pos, color: e.def.palette["B"] ?? 0xffffff, scale: 1.6, duration: 0.25)
    }

    /// Hook: called right after an enemy is created and added to the world.
    func enemySpawned(_ e: Enemy) {
        // Keep waves readable: at most two mimics / beam turrets / summoners / supports per room.
        if capsPerRoom(e.def.behavior) {
            let same = enemies.filter { !$0.dead && $0 !== e && $0.room === e.room && $0.def.behavior == e.def.behavior }.count
            if same >= 2 {
                e.dead = true
                e.node.removeFromParent()
                // Keep the wave size: swap in a regular foe from this biome instead.
                if let d = Enemies.pool(biome: state.biome).filter({ !capsPerRoom($0.behavior) }).randomElement() {
                    spawnEnemy(d, at: e.pos, room: e.room, elite: e.elite)
                }
                return
            }
        }
        if e.def.behavior == .laser { e.attackTimer = Double.random(in: 1.2...2.2) }
        if e.def.behavior == .mimic { e.aiTimer = 9 }
    }

    private func capsPerRoom(_ b: Behavior) -> Bool {
        switch b {
        case .mimic, .laser, .summoner, .support: return true
        default: return false
        }
    }

    func updateEnemies(_ rawDT: TimeInterval) {
        let dt = rawDT * Double(enemyTimeScale)
        debugWarpIfRequested()
        for e in enemies where !e.dead {
            e.animClock += dt
            if e.spawnTimer > 0 {
                e.spawnTimer -= rawDT
                e.node.alpha = CGFloat(max(0.15, 1 - e.spawnTimer / 0.9)) * e.fade
                if e.spawnTimer <= 0 { e.node.alpha = e.fade }
                e.updateVisual(facing: 0)
                continue
            }
            e.flash -= rawDT
            tickStatus(e, dt)
            if e.dead { continue }
            if e.isBoss { updateBoss(e, dt) } else { updateRegular(e, dt) }
            if e.dead { continue }

            // Contact damage
            let contact = e.isBoss ? 2 : e.def.contact
            if contact > 0 && !e.hidden && !gameOver && e.pos.dist(player.pos) < e.radius + player.radius {
                hurtPlayer(contact)
            }
            e.node.alpha = e.fade
            e.updateVisual(facing: player.pos.x - e.pos.x)
        }

        // Soft separation so enemies don't stack
        let live = enemies.filter { $0.active && !$0.isBoss && $0.def.behavior != .ghost }
        if live.count > 1 {
            for i in 0..<(live.count - 1) {
                for j in (i + 1)..<live.count {
                    let a = live[i], b = live[j]
                    let d = b.pos - a.pos
                    let len = d.length
                    let minD = a.radius + b.radius
                    if len > 0.01 && len < minD {
                        let push = d.normalized * ((minD - len) * 0.5)
                        if a.def.speed > 0 { level.move(&a.pos, radius: a.radius, by: push * -1) }
                        if b.def.speed > 0 { level.move(&b.pos, radius: b.radius, by: push) }
                    }
                }
            }
        }

        blockShieldedShots(rawDT)
        updateEnemyFX(rawDT)

        enemies.removeAll { e in
            if e.dead {
                cleanupEnemy(e)
                e.node.removeFromParent()
                return true
            }
            return false
        }
    }

    /// Debug: RD_WARP=boss puts the player at the boss room's entrance on the first frame (for quick boss testing);
    /// RD_BOSS_P2=1 starts the boss at half health so its phase-2 twist shows up right away.
    private func debugWarpIfRequested() {
        guard !fx.warped else { return }
        fx.warped = true
        fx.forcePhase2 = ProcessInfo.processInfo.environment["RD_BOSS_P2"] == "1"
        guard ProcessInfo.processInfo.environment["RD_WARP"] == "boss",
              let r = level.rooms.first(where: { $0.type == .boss }) else { return }
        player.pos = r.worldPoint(0.5, 0.25)
        player.node.position = player.pos
    }

    /// Removes everything an enemy owns in the world (telegraphs, orbiting shots).
    func cleanupEnemy(_ e: Enemy) {
        e.marker?.removeFromParent()
        e.marker = nil
        e.sniperLine?.removeFromParent()
        e.sniperLine = nil
        for o in e.orbs where !o.dead {
            o.dead = true
            burst(at: o.pos, color: UIColor(hex: e.bulletColor), count: 2, speed: 40, life: 0.2)
        }
        e.orbs.removeAll()
    }

    private func tickStatus(_ e: Enemy, _ dt: TimeInterval) {
        if e.freeze > 0 { e.freeze -= dt }
        if e.burn > 0 {
            e.burn -= dt
            e.burnTick -= dt
            if e.burnTick <= 0 {
                e.burnTick = 0.5
                damageEnemy(e, state.skillLevel > 1 && state.hero.skill == .flameNova ? 2 : 1, crit: false)
                burst(at: e.pos, color: UIColor(hex: 0xff8a2a), count: 2, speed: 40, life: 0.3)
            }
        }
        if e.poison > 0 && !e.dead {
            e.poison -= dt
            e.poisonTick -= dt
            if e.poisonTick <= 0 {
                e.poisonTick = 0.6
                damageEnemy(e, 1, crit: false)
            }
        }
    }

    // MARK: - Regular enemies

    private func updateRegular(_ e: Enemy, _ dt: TimeInterval) {
        let def = e.def
        let slow: CGFloat = e.freeze > 0 ? 0.45 : 1
        let toP = player.pos - e.pos
        let dist = toP.length
        let dirP = toP.normalized
        var move = CGPoint.zero
        var speed = def.speed * (e.empower > 0 ? 1.35 : 1) * state.foeSpeed
        let cdt = CGFloat(dt)
        var generic = true
        if e.empower > 0 { e.empower -= dt }

        switch def.behavior {
        case .chase:
            move = dirP
        case .ranged:
            move = keepDistance(e, toP, near: 140, far: 270, dt)
        case .stationary:
            move = .zero
        case .flyer:
            e.flyClock += dt
            let side = CGPoint(x: -dirP.y, y: dirP.x) * CGFloat(sin(e.flyClock * 3))
            move = (dirP * (dist > 90 || def.contact > 0 ? 1 : -0.3) + side * 0.9).normalized
        case .charger:
            if e.chargeTime > 0 {
                e.chargeTime -= dt
                let (hx, hy) = level.move(&e.pos, radius: e.radius, by: e.moveDir * (def.speed * 4.2 * slow * cdt))
                if hx || hy {
                    e.chargeTime = 0
                    shake(4)
                    burst(at: e.pos, color: .white, count: 6, speed: 80)
                }
                return
            }
            e.wanderTimer -= dt
            if e.wanderTimer <= 0 { e.wanderTimer = 1.2; e.wanderDir = (dirP + .polar(rnd(0, .pi * 2), 0.6)).normalized }
            move = e.wanderDir * 0.6
        case .bomber:
            if e.fuse > 0 {
                e.fuse -= dt
                if e.fuse <= 0 {
                    explode(at: e.pos, radius: 62, damage: 2, friendly: false, color: 0xff6a2a)
                    killEnemy(e)
                }
                return
            }
            move = dirP
            speed *= 1.1
            if dist < 46 { e.fuse = 0.55 }
        default:
            switch behave(e, dt, toP) {
            case .handled:
                return
            case .go(let m, let attacks, let mult):
                move = m
                generic = attacks
                speed *= mult
            }
        }

        e.vel = e.vel * max(0, 1 - 9 * cdt)
        if def.speed <= 0 { e.vel = .zero }
        if e.telegraph > 0 && !def.floats { move = move * 0.2 }
        let step = move * (speed * slow * cdt) + e.vel * cdt
        if def.behavior == .ghost {
            e.pos += step
            clampToRoom(e)
        } else {
            level.move(&e.pos, radius: e.radius, by: step)
        }

        // Burning trail
        if let tc = def.trail {
            e.trailClock -= dt
            if e.trailClock <= 0 && (move.length > 0.1 || e.vel.length > 20) {
                e.trailClock = def.radius < 10 ? 0.45 : 0.3
                spawnPuddle(at: e.pos + CGPoint(x: 0, y: -4), radius: def.radius < 10 ? 12 : 16, life: def.radius < 10 ? 1.6 : 2.6, color: tc)
            }
        }

        // Bursts in progress
        if e.burstLeft > 0 {
            e.burstTimer -= dt
            if e.burstTimer <= 0 {
                e.burstLeft -= 1
                e.burstTimer = 0.13
                enemyBullet(e.pos, toP.angle + rnd(-0.08, 0.08), speed: def.bulletSpeed, color: def.bulletColor, damage: def.damage)
                Audio.shared.play(.enemyShoot, volume: 0.5)
            }
        }

        // Attack cycle with a short telegraph flash
        let hasAttack: Bool
        if case .none = def.attack { hasAttack = def.behavior == .charger } else { hasAttack = true }
        guard hasAttack, generic, !e.hidden, !gameOver else { return }
        let rate: Double = e.empower > 0 ? 1.6 : 1
        if e.telegraph > 0 {
            e.telegraph -= dt
            if case .sniper = def.attack, let line = e.sniperLine {
                line.alpha = CGFloat(0.3 + 0.7 * (1 - e.telegraph / 0.7))
            }
            if e.telegraph <= 0 {
                enemyAttack(e)
                e.attackTimer = def.interval * Double.random(in: 0.85...1.2) * (e.elite ? 0.7 : 1)
            }
        } else {
            e.attackTimer -= dt * Double(slow) * rate
            if e.attackTimer <= 0 && dist < 540 {
                if case .spiral = def.attack {
                    enemyAttack(e)
                    e.attackTimer = def.interval
                } else if case .sniper = def.attack {
                    e.telegraph = 0.7
                    e.sniperAngle = toP.angle
                    let line = SKSpriteNode(color: UIColor(hex: 0xff3a3a, alpha: 0.6), size: CGSize(width: 700, height: 2))
                    line.anchorPoint = CGPoint(x: 0, y: 0.5)
                    line.position = e.pos
                    line.zRotation = e.sniperAngle
                    line.zPosition = 6
                    world.addChild(line)
                    e.sniperLine = line
                } else if case .orbit = def.attack, e.orbs.isEmpty {
                    e.attackTimer = 0.5
                } else {
                    e.telegraph = 0.35
                }
            }
        }
    }

    /// Hover between `near` and `far` from the player, wandering a little.
    func keepDistance(_ e: Enemy, _ toP: CGPoint, near: CGFloat, far: CGFloat, _ dt: TimeInterval) -> CGPoint {
        let dist = toP.length
        let dirP = toP.normalized
        e.wanderTimer -= dt
        if e.wanderTimer <= 0 {
            e.wanderTimer = Double.random(in: 0.8...1.8)
            e.wanderDir = .polar(rnd(0, .pi * 2))
        }
        if dist > far { return (dirP + e.wanderDir * 0.4).normalized }
        if dist < near { return (dirP * -1 + e.wanderDir * 0.3).normalized }
        return e.wanderDir * 0.6
    }

    /// Keeps wall-phasing enemies inside their room.
    func clampToRoom(_ e: Enemy) {
        let r = e.room
        let minX = (CGFloat(r.x0) + 1.2) * K.tile, maxX = (CGFloat(r.x0 + r.w) - 1.2) * K.tile
        let minY = (CGFloat(r.y0) + 1.2) * K.tile, maxY = (CGFloat(r.y0 + r.h) - 1.2) * K.tile
        e.pos.x = min(max(e.pos.x, minX), maxX)
        e.pos.y = min(max(e.pos.y, minY), maxY)
    }

    func enemyAttack(_ e: Enemy) {
        let def = e.def
        let a = (player.pos - e.pos).angle
        let extra = e.elite ? 1 : 0
        switch def.attack {
        case .none:
            if def.behavior == .charger {
                e.moveDir = (player.pos - e.pos).normalized
                e.chargeTime = 0.6
            }
        case .aimed(let n, let spread):
            fan(e.pos, angle: a, count: n + extra * 2, spread: n + extra * 2 > 1 ? max(spread, 0.3) : 0,
                speed: def.bulletSpeed, color: def.bulletColor, damage: def.damage)
        case .ring(let n):
            ring(e.pos, count: n + extra * 4, speed: def.bulletSpeed * 0.9, color: def.bulletColor, offset: rnd(0, 1), damage: def.damage)
        case .burst(let n):
            e.burstLeft = n + extra
            e.burstTimer = 0
        case .homing(let n):
            for i in 0..<(n + extra) {
                let b = enemyBullet(e.pos, a + CGFloat(i) * 0.4 - 0.2 * CGFloat(n + extra - 1), speed: 110, color: def.bulletColor, damage: def.damage, size: 4)
                b.homing = 1.6
                b.life = 4
            }
        case .sniper:
            e.sniperLine?.removeFromParent()
            e.sniperLine = nil
            enemyBullet(e.pos, e.sniperAngle, speed: def.bulletSpeed, color: def.bulletColor, damage: def.damage, size: 3)
            if e.elite {
                enemyBullet(e.pos, e.sniperAngle + 0.2, speed: def.bulletSpeed, color: def.bulletColor, damage: def.damage, size: 3)
                enemyBullet(e.pos, e.sniperAngle - 0.2, speed: def.bulletSpeed, color: def.bulletColor, damage: def.damage, size: 3)
            }
        case .spiral:
            for k in 0..<(3 + extra) {
                enemyBullet(e.pos, e.spiral + CGFloat(k) * .pi * 2 / CGFloat(3 + extra), speed: def.bulletSpeed, color: def.bulletColor)
            }
            e.spiral += 0.35
            return
        case .curve(let n):
            // Shots fan out wide and bend back toward the aim line.
            let count = n + extra * 2
            for i in 0..<count {
                let t = count > 1 ? CGFloat(i) / CGFloat(count - 1) - 0.5 : 0
                curveShot(e.pos, a + t * 2.2, speed: def.bulletSpeed, turn: -t * 2.0, color: def.bulletColor, time: 1.6, size: 3)
            }
        case .lob(let n):
            let count = n + extra
            for i in 0..<count {
                let spot = i == 0 ? player.pos : player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(45, 80))
                lob(from: e.pos + CGPoint(x: 0, y: 10), to: spot, duration: 1.0 + 0.08 * Double(i), radius: 32,
                    color: def.bulletColor, puddle: def.lobPuddle ? 0xff7a2a : nil)
            }
        case .orbit:
            for o in e.orbs where !o.dead {
                let aim = (player.pos - o.pos).angle + rnd(-0.04, 0.04)
                o.vel = .polar(aim, def.bulletSpeed)
                o.life = 4
            }
            e.orbs.removeAll()
            e.aiTimer2 = 0.7
        }
        Audio.shared.play(.enemyShoot, volume: 0.6)
    }

    // MARK: - Bosses

    private func updateBoss(_ e: Enemy, _ dt: TimeInterval) {
        guard let bd = e.boss, !gameOver else { return }
        let toP = player.pos - e.pos
        let dist = toP.length
        let cdt = CGFloat(dt)

        if !e.phase2 && fx.forcePhase2 && e.hp >= e.maxHP / 2 { e.hp = e.maxHP / 2 - 1 }
        if !e.phase2 && e.hp < e.maxHP / 2 {
            e.phase2 = true
            e.aiState = bd.phase2Moves.isEmpty ? 0 : 1
            hud.toast("\(bd.name) is enraged!", color: UIColor(hex: 0xff5a5a))
            freeze(0.12, shake: 14)
            Audio.shared.play(.roar)
            e.flash = 0.35
            pulse(at: e.pos, color: bd.bulletColor, scale: 6, duration: 0.6)
        }

        bossAmbient(e, bd, dt)

        guard let mv = e.move else {
            e.bossTimer -= dt
            let want: CGPoint = dist > 170 ? toP.normalized : toP.normalized * -0.6
            level.move(&e.pos, radius: e.radius * 0.8, by: want * (bd.speed * state.foeSpeed * cdt))
            if e.bossTimer <= 0 {
                var options = (bd.moves + (e.phase2 ? bd.phase2Moves : [])).filter { $0 != e.lastMove }
                if enemies.filter({ !$0.dead && !$0.isBoss }).count >= 5 { options.removeAll { $0 == .summon || $0 == .graveCall } }
                var next = options.randomElement() ?? bd.moves[0]
                if e.aiState == 1, let twist = bd.phase2Moves.first {
                    next = twist
                    e.aiState = 0
                }
                e.move = next
                e.lastMove = next
                e.moveClock = 0
                e.moveStep = 0
                e.fireAcc = 0
                e.lockedAngle = toP.angle
                e.telegraph = 0.25
            }
            return
        }

        if e.telegraph > 0 { e.telegraph -= dt; return }
        e.moveClock += dt
        let p2 = e.phase2
        let col = bd.bulletColor
        var done = false

        switch mv {
        case .ringBurst:
            if e.bossStep(every: 0.45, count: 3) {
                ring(e.pos, count: p2 ? 22 : 16, speed: 150, color: col, offset: CGFloat(e.moveStep) * 0.2)
                Audio.shared.play(.enemyShoot)
            }
            done = e.moveClock > 1.6
        case .aimedVolley:
            if e.bossStep(every: 0.32, count: p2 ? 5 : 4) {
                fan(e.pos, angle: (player.pos - e.pos).angle, count: 5, spread: 0.7, speed: 220, color: col)
                Audio.shared.play(.enemyShoot)
            }
            done = e.moveClock > 1.8
        case .charge:
            if e.chargeDelay > 0 {
                e.chargeDelay -= dt
                e.flash = 0.05
                if e.chargeDelay <= 0 { e.chargeTime = 0.6 }
            } else if e.chargeTime > 0 {
                e.chargeTime -= dt
                let (hx, hy) = level.move(&e.pos, radius: e.radius * 0.8, by: e.moveDir * (430 * cdt))
                if p2 && (bd.id == "tyrant" || bd.id == "bramble") {
                    e.trailClock -= dt
                    if e.trailClock <= 0 {
                        e.trailClock = 0.07
                        spawnPuddle(at: e.pos, radius: 20, life: 3, color: bd.id == "tyrant" ? 0xff7a2a : 0x6ab04a)
                    }
                }
                if hx || hy {
                    e.chargeTime = 0
                    shake(10)
                    ring(e.pos, count: 10, speed: 160, color: col)
                    Audio.shared.play(.explode, volume: 0.6)
                }
            } else if e.moveStep < 2 {
                e.moveStep += 1
                e.moveDir = (player.pos - e.pos).normalized
                e.chargeDelay = 0.5
                telegraphLine(from: e.pos, angle: e.moveDir.angle, length: 420, width: e.radius * 1.4, color: col, duration: 0.5)
            } else {
                done = true
            }
        case .summon:
            if e.bossStep(every: 1, count: 1) {
                let n = p2 ? 4 : 3
                for i in 0..<n {
                    let id = bd.minions[i % bd.minions.count]
                    let spot = e.pos + CGPoint.polar(CGFloat(i) / CGFloat(n) * .pi * 2, 70)
                    let pos = level.collides(spot, 12) ? level.randomFloor(in: e.room, awayFrom: player.pos, minDist: 100, margin: 2) : spot
                    spawnEnemy(Enemies.get(id), at: pos, room: e.room, elite: false)
                }
                Audio.shared.play(.roar, volume: 0.5)
            }
            done = e.moveClock > 1.2
        case .spiral:
            e.fireAcc += dt
            let arms = p2 ? 3 : 2
            while e.fireAcc >= 0.075 {
                e.fireAcc -= 0.075
                for k in 0..<arms {
                    enemyBullet(e.pos, e.spiral + CGFloat(k) * .pi * 2 / CGFloat(arms), speed: 140, color: col)
                }
                e.spiral += 0.23
            }
            done = e.moveClock > 3.2
        case .spikes:
            if e.bossStep(every: 0.22, count: p2 ? 9 : 6) {
                let target = player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(0, 46))
                spawnHazard(at: target, radius: 40, delay: 0.85, damage: 1, color: 0x8fe8ff)
            }
            done = e.moveClock > 2.6
        case .homingShards:
            if e.bossStep(every: 0.8, count: 2) {
                for i in 0..<(p2 ? 8 : 6) {
                    let b = enemyBullet(e.pos, CGFloat(i) / CGFloat(p2 ? 8 : 6) * .pi * 2, speed: 120, color: col, size: 4)
                    b.homing = 1.2
                    b.life = 4.5
                }
                Audio.shared.play(.enemyShoot)
            }
            done = e.moveClock > 2.0
        case .gapRing:
            if e.bossStep(every: 0.6, count: 3) {
                ring(e.pos, count: p2 ? 36 : 30, speed: 135, color: col, offset: rnd(0, 1), gapAt: rnd(0, .pi * 2), gapWidth: 0.42)
                Audio.shared.play(.enemyShoot)
            }
            done = e.moveClock > 2.2
        case .flameSweep:
            e.fireAcc += dt
            while e.fireAcc >= 0.04 {
                e.fireAcc -= 0.04
                let a = e.lockedAngle + CGFloat(sin(e.moveClock * 2.4)) * 1.05
                enemyBullet(e.pos, a + rnd(-0.05, 0.05), speed: p2 ? 260 : 220, color: bd.id == "primordial" ? 0xff5ad8 : 0xff8a2a, size: 2)
            }
            done = e.moveClock > 2.5
        case .quake:
            if e.moveStep == 0 {
                e.moveStep = 1
                e.lift = 0
            }
            e.lift = e.moveClock < 0.3 ? CGFloat(e.moveClock / 0.3) * 40 : max(0, 40 - CGFloat((e.moveClock - 0.3) / 0.12) * 40)
            if e.moveClock > 0.42 && e.moveStep < 4 && e.moveClock >= 0.42 + Double(e.moveStep - 1) * 0.3 {
                e.moveStep += 1
                ring(e.pos, count: p2 ? 30 : 24, speed: 170, color: col, offset: CGFloat(e.moveStep) * 0.13)
                shake(8)
                Audio.shared.play(.explode, volume: 0.5)
            }
            done = e.moveClock > 1.8
        case .meteor:
            if e.bossStep(every: 0.15, count: p2 ? 16 : 11) {
                let target = e.moveStep % 3 == 0 ? player.pos : level.randomFloor(in: e.room, awayFrom: .zero, minDist: 0, margin: 1)
                spawnHazard(at: target, radius: 46, delay: 1.0, damage: 2, color: bd.id == "primordial" ? 0xc77dff : 0xff6a2a)
            }
            done = e.moveClock > 2.8
        case .teleport:
            if e.moveStep == 0 {
                e.moveStep = 1
            }
            if e.moveStep == 1 {
                e.fade = CGFloat(max(0.1, 1 - e.moveClock / 0.25))
                if e.moveClock > 0.3 {
                    e.moveStep = 2
                    e.hidden = true
                    burst(at: e.pos, color: UIColor(hex: col), count: 10, speed: 100)
                    e.pos = level.randomFloor(in: e.room, awayFrom: player.pos, minDist: 180, margin: 3)
                    telegraphRing(at: e.pos, radius: 20, color: col, duration: 0.3)
                }
            } else if e.moveStep == 2 {
                e.fade = CGFloat(min(1, 0.1 + (e.moveClock - 0.3) / 0.25))
                if e.moveClock > 0.6 {
                    e.moveStep = 3
                    e.fade = 1
                    e.hidden = false
                    ring(e.pos, count: p2 ? 16 : 12, speed: 160, color: col)
                }
            }
            done = e.moveClock > 0.9
        default:
            done = bossSpecialMove(e, bd, mv, dt)
        }

        if done {
            e.move = nil
            e.lift = 0
            e.fade = 1
            e.hidden = false
            e.burstLeft = 0
            e.bossTimer = p2 ? 0.6 : 1.1
        }
    }

    /// A translucent strip showing where a charge / dash will travel (cosmetic).
    func telegraphLine(from p: CGPoint, angle: CGFloat, length: CGFloat, width: CGFloat, color: UInt32, duration: TimeInterval) {
        let len = min(length, rayLength(from: p, angle: angle, max: length))
        let s = SKSpriteNode(color: UIColor(hex: color, alpha: 0.28), size: CGSize(width: len, height: width))
        s.anchorPoint = CGPoint(x: 0, y: 0.5)
        s.position = p
        s.zRotation = angle
        s.zPosition = 5
        let edge = SKSpriteNode(color: UIColor(hex: color, alpha: 0.8), size: CGSize(width: len, height: 2))
        edge.anchorPoint = CGPoint(x: 0, y: 0.5)
        s.addChild(edge)
        s.run(.sequence([.wait(forDuration: duration), .fadeOut(withDuration: 0.1), .removeFromParent()]))
        world.addChild(s)
    }

    func spawnHazard(at p: CGPoint, radius: CGFloat, delay: TimeInterval, damage: Int, color: UInt32) {
        let h = Hazard(at: p, radius: radius, delay: delay, damage: damage, color: color)
        world.addChild(h.node)
        hazards.append(h)
    }

    func updateHazards(_ dt: TimeInterval) {
        let sdt = dt * Double(enemyTimeScale)
        for h in hazards where !h.dead {
            h.delay -= sdt
            h.fill.setScale(CGFloat(max(0.05, 1 - h.delay / h.total)))
            if h.delay <= 0 {
                h.dead = true
                explode(at: h.pos, radius: h.radius, damage: h.damage, friendly: false, color: 0xffa53a)
                h.node.removeFromParent()
                if let s = fx.shardHazards.removeValue(forKey: ObjectIdentifier(h)) {
                    ring(h.pos, count: s.count, speed: 120, color: s.color, offset: rnd(0, 1))
                }
            }
        }
        hazards.removeAll { $0.dead }
        if hazards.isEmpty && !fx.shardHazards.isEmpty { fx.shardHazards.removeAll() }
    }
}

extension GameScene {
    /// Called once at the end of didMove: monster systems hook in here.
    func setupMonsterExtras() {}
    /// Called every frame (not while a modal is open), after updatePickups.
    func updateMonsterExtras(_ dt: TimeInterval) {}
    /// Called by damageEnemy right after the hit lands (before a possible kill): hit reactions.
    func enemyWasHit(_ e: Enemy, _ dmg: Int, crit: Bool, dir: CGPoint) {}
}
