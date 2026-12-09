import SpriteKit

/// Result of a behaviour tick: either a movement request (direction, whether the generic attack cycle may run,
/// speed multiplier) or `.handled` when the behaviour moved the enemy itself this frame.
enum AIStep {
    case go(CGPoint, Bool, CGFloat)
    case handled
}

extension GameScene {
    // MARK: - Dispatcher for the newer behaviours

    func behave(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        switch e.def.behavior {
        case .summoner: return behaveSummoner(e, dt, toP)
        case .teleporter: return behaveTeleporter(e, dt, toP)
        case .burrower: return behaveBurrower(e, dt, toP)
        case .shielder: return behaveShielder(e, dt, toP)
        case .support: return behaveSupport(e, dt, toP)
        case .mineLayer: return behaveMineLayer(e, dt, toP)
        case .lobber: return .go(keepDistance(e, toP, near: 150, far: 280, dt), true, 1)
        case .dasher: return behaveDasher(e, dt, toP)
        case .orbiter: return behaveOrbiter(e, dt, toP)
        case .laser: return behaveLaser(e, dt, toP)
        case .mimic: return behaveMimic(e, dt, toP)
        case .ghost: return behaveGhost(e, dt, toP)
        case .leaper: return behaveLeaper(e, dt, toP)
        case .chase, .ranged, .stationary, .flyer, .charger, .bomber: return .go(toP.normalized, true, 1)
        }
    }

    // MARK: Summoner - calls minions out of telegraphed circles

    private func behaveSummoner(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        let mv = keepDistance(e, toP, near: 170, far: 300, dt)
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 1.6...2.6) }
        e.aiTimer -= dt
        if e.aiState == 1 && e.aiTimer <= 0 {
            let mine = enemies.filter { $0.master === e && !$0.dead }.count
            let crowd = enemies.filter { !$0.dead && $0.room === e.room }.count
            guard mine < (e.elite ? 4 : 3), crowd < 14 else { e.aiTimer = 1.2; return .go(mv, true, 1) }
            let marker = SKNode()
            for i in 0..<2 {
                var spot = e.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(38, 64))
                if level.collides(spot, 10) { spot = e.pos + CGPoint.polar(CGFloat(i) * .pi, 20) }
                let r = pixelSprite(PixelArt.ring(radius: 10, thickness: 1, color: e.def.bulletColor))
                r.position = spot
                r.yScale = 0.55
                r.run(.repeatForever(.sequence([.scaleX(to: 1.25, duration: 0.15), .scaleX(to: 0.85, duration: 0.15)])))
                marker.addChild(r)
            }
            marker.zPosition = 5
            world.addChild(marker)
            e.marker = marker
            e.aiState = 2
            e.aiTimer = 0.9
            e.flash = 0.08
            Audio.shared.play(.skill, volume: 0.35)
        } else if e.aiState == 2 {
            e.animClock += dt * 2
            if e.aiTimer <= 0 {
                if let m = e.marker, let id = e.def.summonID {
                    for c in m.children {
                        let s = spawnEnemy(Enemies.get(id), at: c.position, room: e.room, elite: false)
                        s.master = e
                        s.spawnTimer = 0.35
                        burst(at: c.position, color: UIColor(hex: e.def.bulletColor), count: 6, speed: 70)
                    }
                    m.removeFromParent()
                }
                e.marker = nil
                e.aiState = 1
                e.aiTimer = e.def.interval * 1.5
            }
            return .go(.zero, false, 1)
        }
        return .go(mv, true, 1)
    }

    // MARK: Teleporter - fades out, a ring marks where it will reappear, then it casts

    private func behaveTeleporter(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 2.0...3.2) }
        e.aiTimer -= dt
        switch e.aiState {
        case 1:
            if e.aiTimer <= 0 && e.telegraph <= 0 {
                e.aiState = 2
                e.aiTimer = 0.3
            }
            return .go(keepDistance(e, toP, near: 170, far: 300, dt), true, 1)
        case 2:
            e.fade = CGFloat(max(0.05, e.aiTimer / 0.3))
            if e.aiTimer <= 0 {
                e.hidden = true
                burst(at: e.pos, color: UIColor(hex: e.def.bulletColor), count: 8, speed: 90)
                var dest = e.pos
                for _ in 0..<12 {
                    let c = player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(150, 250))
                    if e.room.containsInner(level.tileCoord(c).0, level.tileCoord(c).1) && !level.collides(c, e.radius) { dest = c; break }
                }
                e.target = dest
                telegraphRing(at: dest, radius: 12, color: e.def.bulletColor, duration: 0.5)
                e.aiState = 3
                e.aiTimer = 0.5
            }
        case 3:
            e.fade = 0
            if e.aiTimer <= 0 {
                e.pos = e.target
                e.aiState = 4
                e.aiTimer = 0.25
            }
        default:
            e.fade = CGFloat(min(1, 1 - e.aiTimer / 0.25))
            if e.aiTimer <= 0 {
                e.fade = 1
                e.hidden = false
                e.aiState = 1
                e.aiTimer = Double.random(in: 2.6...3.6)
                e.attackTimer = min(e.attackTimer, 0.15)
            }
        }
        return .handled
    }

    // MARK: Burrower - digs in, a mound tracks the player, a warning ring, then it erupts

    private func moundTexture(_ c: UInt32) -> SKTexture {
        PixelArt.texture("mound_\(c)", EnemyArt.ol(["...hBBB...", ".hBBBBBbb.", "hBBBbBBBbb", "bbBBBBBbbb"]),
                         ["k": EnemyArt.ink, "B": c, "h": lighten(c, 0.35), "b": darken(c, 0.35)])
    }

    private func behaveBurrower(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 1.2...2.2) }
        e.aiTimer -= dt
        let cdt = CGFloat(dt)
        switch e.aiState {
        case 1: // surfaced, shuffling toward the player
            if e.aiTimer <= 0 {
                e.aiState = 2
                e.aiTimer = 0.4
                burst(at: e.pos, color: UIColor(hex: e.def.moundColor), count: 8, speed: 60)
            }
            return .go(toP.normalized * 0.45, false, 1)
        case 2: // digging
            e.lift = -CGFloat((0.4 - max(0, e.aiTimer)) / 0.4) * 14
            e.fade = CGFloat(max(0, e.aiTimer / 0.4))
            if e.aiTimer <= 0 {
                e.hidden = true
                e.sprite.isHidden = true
                e.shadow.isHidden = true
                e.fade = 1
                if e.mound == nil {
                    let m = pixelSprite(moundTexture(e.def.moundColor), scale: e.elite ? 1.3 : 1)
                    m.position = CGPoint(x: 0, y: -6)
                    e.node.addChild(m)
                    e.mound = m
                }
                e.mound?.isHidden = false
                e.aiState = 3
                e.aiTimer = Double.random(in: 1.5...2.3)
            }
        case 3: // tunnelling toward the player
            level.move(&e.pos, radius: e.radius * 0.7, by: toP.normalized * (e.def.speed * 1.5 * cdt))
            e.trailClock -= dt
            if e.trailClock <= 0 {
                e.trailClock = 0.12
                burst(at: e.pos + CGPoint(x: 0, y: -8), color: UIColor(hex: e.def.moundColor), count: 2, speed: 40, size: 3, life: 0.35)
            }
            e.mound?.position.x = CGFloat(sin(e.animClock * 30)) * 1.5
            if e.aiTimer <= 0 || toP.length < 26 {
                e.aiState = 4
                e.aiTimer = 0.65
                telegraphRing(at: e.pos, radius: 16, color: 0xff5a3a, duration: 0.6)
            }
        case 4: // rumbling warning
            e.mound?.position.x = CGFloat(sin(e.animClock * 60)) * 2.5
            if e.aiTimer <= 0 {
                e.hidden = false
                e.sprite.isHidden = false
                e.shadow.isHidden = false
                e.mound?.isHidden = true
                e.lift = -10
                e.aiState = 5
                e.aiTimer = 0.18
                shake(5)
                burst(at: e.pos, color: UIColor(hex: e.def.moundColor), count: 14, speed: 140, size: 4)
                if player.pos.dist(e.pos) < e.radius + 18 { hurtPlayer(1) }
                enemyAttack(e)
            }
        default: // popping out
            e.lift = -CGFloat(max(0, e.aiTimer) / 0.18) * 10
            if e.aiTimer <= 0 {
                e.lift = 0
                e.aiState = 1
                e.aiTimer = e.def.interval * Double.random(in: 0.9...1.3)
            }
        }
        return .handled
    }

    // MARK: Shield-bearer - slowly turns its shield toward the player

    private func behaveShielder(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        let want = toP.angle
        var diff = want - e.facing
        while diff > .pi { diff -= 2 * .pi }
        while diff < -.pi { diff += 2 * .pi }
        let turn = CGFloat(dt) * (e.elite ? 1.7 : 1.2) * (e.freeze > 0 ? 0.5 : 1)
        // The shield swings aside while it winds up and just after it fires: a clear window to hit it.
        if e.telegraph > 0 { e.shieldDown = 1.1 } else if e.shieldDown > 0 { e.shieldDown -= dt }
        if e.shieldDown <= 0 { e.facing += max(-turn, min(turn, diff)) }
        return .go(toP.length > 95 ? toP.normalized : .zero, true, 1)
    }

    /// Shield-bearers destroy friendly shots that hit their shield from the front.
    func blockShieldedShots(_ dt: TimeInterval) {
        let shielded = enemies.filter { $0.shieldNode != nil && $0.active && $0.shieldDown <= 0 }
        guard !shielded.isEmpty else { return }
        for b in projectiles where b.friendly && !b.dead && !b.boomerang {
            for e in shielded {
                let next = b.pos + b.vel * CGFloat(dt)
                let reach = e.radius + 12
                let rel = b.pos - e.pos
                guard rel.length < reach || (next - e.pos).length < reach else { continue }
                guard angleDiff(rel.angle, e.facing) < 1.15, b.vel.x * -rel.x + b.vel.y * -rel.y > 0 else { continue }
                if b.explode > 0 { continue }
                b.dead = true
                let at = e.pos + CGPoint.polar(e.facing, e.radius * 0.9)
                burst(at: at, color: UIColor(hex: e.def.shieldPal["S"] ?? 0xffffff), count: 4, speed: 90, size: 3, life: 0.2)
                e.shieldNode?.run(.sequence([.scale(to: 1.15, duration: 0.04), .scale(to: 1, duration: 0.08)]))
                Audio.shared.play(.hit, volume: 0.25)
                break
            }
        }
    }

    // MARK: Support - heals or empowers nearby allies after a visible charge-up

    private func behaveSupport(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 1.5...2.5) }
        e.aiTimer -= dt
        var mv = keepDistance(e, toP, near: 190, far: 320, dt)
        let allies = enemies.filter { $0 !== e && $0.active && !$0.isBoss && $0.room === e.room }
        if let nearest = allies.min(by: { $0.pos.dist(e.pos) < $1.pos.dist(e.pos) }), nearest.pos.dist(e.pos) > 140 {
            mv = (mv + (nearest.pos - e.pos).normalized).normalized
        }
        let heal = e.def.support == 0
        let col: UInt32 = heal ? 0x7aff8a : 0xff8a2a
        if e.aiState == 1 && e.aiTimer <= 0 {
            let targets = allies.filter { $0.pos.dist(e.pos) < 170 && (!heal || $0.hp < $0.maxHP) }
            if targets.isEmpty {
                e.aiTimer = 0.8
            } else {
                e.aiState = 2
                e.aiTimer = 0.7
                let r = pixelSprite(PixelArt.ring(radius: 20, thickness: 1, color: col))
                r.setScale(0.2)
                r.yScale = 0.12
                r.zPosition = -1.5
                r.position = CGPoint(x: 0, y: -8)
                r.run(.sequence([.group([.scaleX(to: 1.6, duration: 0.7), .scaleY(to: 0.9, duration: 0.7)]), .removeFromParent()]))
                e.node.addChild(r)
                Audio.shared.play(.skill, volume: 0.3)
            }
        } else if e.aiState == 2 {
            if e.aiTimer <= 0 {
                for a in allies where a.pos.dist(e.pos) < 175 {
                    if heal {
                        let amount = max(2, a.maxHP / 4)
                        a.hp = min(a.maxHP, a.hp + amount)
                        floatIcon(heal: true, at: a.pos)
                    } else {
                        a.empower = 4.5
                        floatIcon(heal: false, at: a.pos)
                    }
                    burst(at: a.pos, color: UIColor(hex: col), count: 5, speed: 60, size: 3)
                }
                pulse(at: e.pos, color: col, scale: 5.5, duration: 0.4)
                Audio.shared.play(.heal, volume: 0.4)
                e.aiState = 1
                e.aiTimer = 3.6
            }
            return .go(.zero, false, 1)
        }
        return .go(mv, true, 1)
    }

    private func floatIcon(heal: Bool, at p: CGPoint) {
        let rows = heal ? [".a.", "aAa", ".a."] : [".a.", "aAa", "a.a"]
        let tex = PixelArt.texture(heal ? "icon_heal" : "icon_haste", EnemyArt.ol(rows),
                                   ["k": EnemyArt.ink, "a": heal ? 0x3ac85a : 0xff6a2a, "A": heal ? 0xc8ffc8 : 0xffe066])
        let s = pixelSprite(tex)
        s.position = p + CGPoint(x: rnd(-6, 6), y: 18)
        s.zPosition = 300
        s.run(.sequence([.group([.moveBy(x: 0, y: 22, duration: 0.7), .sequence([.wait(forDuration: 0.4), .fadeOut(withDuration: 0.3)])]),
                         .removeFromParent()]))
        world.addChild(s)
    }

    // MARK: Mine-layer - wanders and drops proximity mines (shooting a mine sets it off harmlessly for you)

    private func behaveMineLayer(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 0.8...1.6) }
        e.aiTimer -= dt
        e.wanderTimer -= dt
        if e.wanderTimer <= 0 {
            e.wanderTimer = Double.random(in: 0.9...1.6)
            e.wanderDir = (CGPoint.polar(rnd(0, .pi * 2)) + toP.normalized * 0.5).normalized
        }
        var mv = e.wanderDir
        if toP.length < 120 { mv = (toP.normalized * -1 + e.wanderDir * 0.4).normalized }
        if e.aiTimer <= 0 {
            e.aiTimer = e.def.interval * Double.random(in: 0.85...1.2)
            let owned = fx.mines.filter { $0.owner === e }.count
            if owned < (e.elite ? 6 : 4) {
                dropMine(at: e.pos + CGPoint(x: 0, y: -4), color: e.def.bulletColor, owner: e)
            }
        }
        return .go(mv, true, 1)
    }

    // MARK: Dasher - shows the lane it will dash down, then dashes

    private func behaveDasher(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 1.0...2.0) }
        e.aiTimer -= dt
        let dist = toP.length
        switch e.aiState {
        case 1:
            if e.aiTimer <= 0 && dist < 400 {
                e.dashLeft = e.elite ? 2 : 1
                startDashWindup(e, warn: 0.6)
                return .handled
            }
            let side = CGPoint(x: -toP.normalized.y, y: toP.normalized.x)
            return .go(dist > 200 ? toP.normalized : (side + toP.normalized * 0.2).normalized * 0.7, false, 1)
        case 2:
            e.telegraph -= dt
            if e.aiTimer <= 0 {
                e.telegraph = 0
                e.aiState = 3
                e.aiTimer2 = 0
                e.trailClock = 0
                Audio.shared.play(.melee, volume: 0.5)
            }
        case 3:
            let stepLen = 560 * CGFloat(dt) * (e.freeze > 0 ? 0.5 : 1)
            let (hx, hy) = level.move(&e.pos, radius: e.radius, by: e.moveDir * stepLen)
            e.aiTimer2 += Double(stepLen)
            e.trailClock -= dt
            if e.trailClock <= 0 {
                e.trailClock = 0.03
                let g = SKSpriteNode(texture: e.sprite.texture, size: e.sprite.size)
                g.xScale = e.sprite.xScale
                g.position = e.pos + e.sprite.position
                g.zPosition = e.node.zPosition - 0.01
                g.color = UIColor(hex: e.def.bulletColor == 0xff5a3a ? 0x8fe8ff : e.def.bulletColor)
                g.colorBlendFactor = 1
                g.alpha = 0.5
                g.run(.sequence([.fadeOut(withDuration: 0.22), .removeFromParent()]))
                world.addChild(g)
            }
            if hx || hy || e.aiTimer2 >= 300 {
                if hx || hy { shake(3); burst(at: e.pos, color: .white, count: 5, speed: 80) }
                if case .none = e.def.attack {} else { enemyAttack(e) }
                e.dashLeft -= 1
                if e.dashLeft > 0 {
                    startDashWindup(e, warn: 0.4)
                } else {
                    e.aiState = 4
                    e.aiTimer = 0.7
                }
            }
        default:
            if e.aiTimer <= 0 {
                e.aiState = 1
                e.aiTimer = e.def.interval * Double.random(in: 0.9...1.3)
            }
        }
        return .handled
    }

    private func startDashWindup(_ e: Enemy, warn: TimeInterval) {
        e.aiState = 2
        e.aiTimer = warn
        e.telegraph = warn
        e.moveDir = (player.pos - e.pos).normalized
        telegraphLine(from: e.pos, angle: e.moveDir.angle, length: 300 + e.radius, width: e.radius * 1.6, color: 0xff5a5a, duration: warn)
    }

    // MARK: Orbiter - keeps shots circling it, then flings them at the player

    private func behaveOrbiter(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        var maxOrbs = 4
        if case .orbit(let n) = e.def.attack { maxOrbs = n }
        if e.elite { maxOrbs += 2 }
        e.orbs.removeAll { $0.dead }
        e.aiTimer2 -= dt
        if e.orbs.count < maxOrbs && e.aiTimer2 <= 0 {
            e.aiTimer2 = 0.45
            let b = enemyBullet(e.pos, 0, speed: 0, color: e.def.bulletColor, size: 3)
            b.life = 999
            e.orbs.append(b)
        }
        e.orbAngle += CGFloat(dt) * (e.telegraph > 0 ? 5.5 : 2.6)
        let r: CGFloat = e.radius + 18
        for (i, o) in e.orbs.enumerated() {
            o.pos = e.pos + CGPoint.polar(e.orbAngle + CGFloat(i) / CGFloat(max(1, e.orbs.count)) * .pi * 2, r) + CGPoint(x: 0, y: 6)
            o.vel = .zero
            o.node.position = o.pos
        }
        return .go(keepDistance(e, toP, near: 150, far: 260, dt), true, 1)
    }

    // MARK: Laser turret - warning line(s), then a sweeping beam

    private func behaveLaser(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 1.0...2.0) }
        e.aiTimer -= dt
        if e.aiState == 1 {
            if e.aiTimer <= 0 && toP.length < 560 && lineOfSight(e.pos, player.pos) {
                let twin = e.def.beams > 1
                let warn: TimeInterval = 0.9
                let fire: TimeInterval = twin ? 2.4 : 1.4
                let dir: CGFloat = Bool.random() ? 1 : -1
                let sweep: CGFloat = twin ? 2.2 : 1.3
                let spin = dir * sweep / CGFloat(fire) * (e.elite ? 1.25 : 1)
                for i in 0..<e.def.beams {
                    let start = toP.angle - dir * sweep * 0.5 + CGFloat(i) * .pi
                    spawnBeam(owner: e, from: e.pos, angle: start, spin: spin, warn: warn, fire: fire, width: twin ? 10 : 12, color: e.def.bulletColor)
                }
                e.telegraph = warn
                e.aiState = 2
                e.aiTimer = warn + fire + 0.1
            }
        } else {
            if e.telegraph > 0 { e.telegraph -= dt }
            if e.aiTimer <= 0 {
                e.aiState = 1
                e.aiTimer = e.def.interval * Double.random(in: 0.9...1.2)
            }
        }
        return .handled
    }

    // MARK: Mimic - dormant disguise; wakes when approached (or when it is the last one left)

    private func behaveMimic(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        switch e.aiState {
        case 0:
            e.hidden = true
            e.aiTimer -= dt
            let others = enemies.contains { !$0.dead && $0 !== e && $0.room === e.room && $0.def.behavior != .mimic }
            if toP.length < 85 || e.aiTimer <= 0 || !others {
                e.aiState = 1
                e.aiTimer = 0.55
                e.telegraph = 0.55
                e.hidden = false
                Audio.shared.play(.roar, volume: 0.35)
                hud.toast("It's a mimic!", color: UIColor(hex: 0xffd23a), small: true)
            }
        case 1:
            e.aiTimer -= dt
            e.telegraph -= dt
            e.jitter = CGFloat(sin(e.animClock * 70)) * 1.5
            if e.aiTimer <= 0 {
                e.jitter = 0
                e.telegraph = 0
                e.aiState = 2
                enemyAttack(e)
                e.attackTimer = e.def.interval
                shake(4)
            }
        default:
            return .go(toP.normalized, true, 1)
        }
        return .handled
    }

    // MARK: Ghost - drifts through walls, fades out of reach, re-forms and fires

    private func behaveGhost(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 2.2...3.4) }
        e.aiTimer -= dt
        e.flyClock += dt
        let side = CGPoint(x: -toP.normalized.y, y: toP.normalized.x) * CGFloat(sin(e.flyClock * 2.2)) * 0.7
        let chase = (toP.normalized * (toP.length > 70 ? 1 : 0.2) + side).normalized
        switch e.aiState {
        case 1:
            let inWall = level.collides(e.pos, e.radius * 0.6)
            e.hidden = inWall
            e.fade += (CGFloat(inWall ? 0.3 : 0.88) - e.fade) * min(1, CGFloat(dt) * 8)
            if e.aiTimer <= 0 { e.aiState = 2; e.aiTimer = 0.35 }
            return .go(chase, !inWall, 1)
        case 2:
            e.fade = 0.25 + 0.6 * CGFloat(max(0, e.aiTimer / 0.35))
            if e.aiTimer <= 0 { e.hidden = true; e.aiState = 3; e.aiTimer = Double.random(in: 1.2...1.7) }
            return .go(chase, false, 1)
        case 3:
            e.fade = 0.2
            e.hidden = true
            if e.aiTimer <= 0 {
                if level.collides(e.pos, e.radius * 0.6) { e.aiTimer = 0.25 } else { e.aiState = 4; e.aiTimer = 0.4; e.telegraph = 0.4 }
            }
            return .go(chase, false, 1.5)
        default:
            e.fade = 0.25 + 0.63 * CGFloat(1 - max(0, e.aiTimer) / 0.4)
            e.telegraph -= dt
            if e.aiTimer <= 0 {
                e.telegraph = 0
                e.hidden = false
                e.aiState = 1
                e.aiTimer = Double.random(in: 2.6...3.6)
                enemyAttack(e)
                e.attackTimer = e.def.interval
            }
            return .go(.zero, false, 1)
        }
    }

    // MARK: Leaper - crouches, then jumps onto a marked spot

    private func behaveLeaper(_ e: Enemy, _ dt: TimeInterval, _ toP: CGPoint) -> AIStep {
        if e.aiState == 0 { e.aiState = 1; e.aiTimer = Double.random(in: 0.8...1.6) }
        e.aiTimer -= dt
        switch e.aiState {
        case 1:
            if e.aiTimer <= 0 && toP.length < 440 {
                e.aiState = 2
                e.aiTimer = 0.4
                e.telegraph = 0.4
            }
        case 2:
            e.telegraph -= dt
            e.squish = 0.8
            if e.aiTimer <= 0 {
                e.telegraph = 0
                e.squish = 1
                var dest = player.pos
                if toP.length > 300 { dest = e.pos + toP.normalized * 300 }
                if level.collides(dest, e.radius) || !e.room.containsInner(level.tileCoord(dest).0, level.tileCoord(dest).1) {
                    dest = level.randomFloor(in: e.room, awayFrom: player.pos, minDist: 40, margin: 2)
                }
                e.origin = e.pos
                e.target = dest
                spawnHazard(at: dest, radius: 34, delay: 0.75, damage: 1, color: e.def.bulletColor)
                e.hidden = true
                e.aiState = 3
                e.aiTimer = 0.75
            }
        case 3:
            let t = CGFloat(min(1, 1 - max(0, e.aiTimer) / 0.75))
            e.pos = e.origin + (e.target - e.origin) * t
            e.lift = 80 * 4 * t * (1 - t)
            if e.aiTimer <= 0 {
                e.pos = e.target
                e.lift = 0
                e.hidden = false
                shake(3)
                if e.elite { enemyAttack(e) }
                e.aiState = 1
                e.aiTimer = e.def.interval * Double.random(in: 0.9...1.3)
            }
        default:
            break
        }
        return .handled
    }
}
