import SpriteKit

extension Enemy {
    /// Fires once per `every` seconds of the current boss move, `count` times in total.
    func bossStep(every: Double, count: Int) -> Bool {
        if moveStep < count && moveClock >= Double(moveStep) * every {
            moveStep += 1
            return true
        }
        return false
    }
}

extension GameScene {
    /// Always-on boss effects (mostly phase-2 twists that run alongside the regular moves).
    func bossAmbient(_ e: Enemy, _ bd: BossDef, _ dt: TimeInterval) {
        guard e.phase2 else { return }
        switch bd.id {
        case "primordial":
            // A slow three-armed spiral keeps turning under every other attack.
            e.ambient += dt
            if e.ambient > 0.32 {
                e.ambient = 0
                e.spiral += 0.5
                for k in 0..<3 { enemyBullet(e.pos, e.spiral + CGFloat(k) * 2.094, speed: 95, color: 0xc77dff) }
            }
        case "crucible", "bramble":
            // Leaves burning slag / thorn patches wherever it walks.
            if e.move == nil {
                e.trailClock -= dt
                if e.trailClock <= 0 {
                    e.trailClock = 0.35
                    spawnPuddle(at: e.pos + CGPoint(x: 0, y: -e.radius * 0.6), radius: 20, life: 3.4,
                                color: bd.id == "crucible" ? 0xff7a2a : 0x6ab04a)
                }
            }
        case "matriarch":
            // Drifting snowflakes fall from above the queen.
            e.ambient += dt
            if e.ambient > 0.9 {
                e.ambient = 0
                let b = enemyBullet(e.pos + CGPoint(x: rnd(-30, 30), y: 30), -.pi / 2 + rnd(-0.6, 0.6), speed: 70, color: 0xe8f8ff, size: 3)
                b.homing = 0.5
                b.life = 5
            }
        default:
            break
        }
    }

    /// Calls minions out of telegraph circles after a short delay.
    func summonWithMarkers(_ e: Enemy, ids: [String], count: Int, delay: TimeInterval = 0.8) {
        for i in 0..<count {
            var spot = e.pos + CGPoint.polar(CGFloat(i) / CGFloat(count) * .pi * 2 + rnd(0, 0.5), rnd(80, 120))
            if level.collides(spot, 14) { spot = level.randomFloor(in: e.room, awayFrom: player.pos, minDist: 110, margin: 2) }
            telegraphRing(at: spot, radius: 12, color: e.bulletColor, duration: delay)
            let id = ids[i % ids.count]
            run(.wait(forDuration: delay)) { [weak self, weak e] in
                guard let self, let e, !e.dead, !self.gameOver else { return }
                let m = self.spawnEnemy(Enemies.get(id), at: spot, room: e.room, elite: false)
                m.spawnTimer = 0.3
                self.burst(at: spot, color: UIColor(hex: e.bulletColor), count: 8, speed: 80)
            }
        }
        Audio.shared.play(.roar, volume: 0.45)
    }

    /// Boss moves added for the new bosses and phase-2 twists. Returns true when the move is finished.
    func bossSpecialMove(_ e: Enemy, _ bd: BossDef, _ mv: BossMove, _ dt: TimeInterval) -> Bool {
        let p2 = e.phase2
        let col = bd.bulletColor
        let aim = (player.pos - e.pos).angle
        switch mv {

        // MARK: Knell, the Crypt Bell
        case .toll:
            let n = p2 ? 4 : 3
            if e.bossStep(every: 0.75, count: n) {
                shake(6)
                pulse(at: e.pos, color: col, scale: 7, duration: 0.5)
                Audio.shared.play(.door, volume: 0.8)
                let g1 = rnd(0, .pi * 2), g2 = g1 + .pi
                let count = 24
                for i in 0..<count {
                    let a = CGFloat(e.moveStep) * 0.13 + CGFloat(i) / CGFloat(count) * .pi * 2
                    if angleDiff(a, g1) < 0.34 || angleDiff(a, g2) < 0.34 { continue }
                    enemyBullet(e.pos, a, speed: 105, color: col, size: 4)
                }
            }
            return e.moveClock > 0.75 * Double(n) + 0.3
        case .bellSlam:
            let slams = p2 ? 3 : 1
            e.fireAcc += dt
            let t = e.fireAcc
            if t < 0.45 {
                e.lift = CGFloat(t / 0.45) * 130
                if t > 0.2 { e.hidden = true }
            } else if e.burstLeft == 0 {
                e.burstLeft = 1
                e.hidden = true
                var dest = player.pos
                if level.collides(dest, e.radius * 0.8) || !e.room.containsInner(level.tileCoord(dest).0, level.tileCoord(dest).1) {
                    dest = level.randomFloor(in: e.room, awayFrom: .zero, minDist: 0, margin: 3)
                }
                e.origin = e.pos
                e.target = dest
                spawnHazard(at: dest, radius: 64, delay: 0.7, damage: 2, color: col)
            } else if e.burstLeft == 1 {
                let u = CGFloat(min(1, (t - 0.45) / 0.7))
                e.pos = e.origin + (e.target - e.origin) * (u * u * (3 - 2 * u))
                e.lift = 130
                if t >= 1.15 {
                    e.burstLeft = 2
                    e.pos = e.target
                    e.lift = 0
                    e.hidden = false
                    shake(14)
                    ring(e.pos, count: p2 ? 14 : 18, speed: 150, color: col, offset: rnd(0, 1))
                    Audio.shared.play(.door)
                }
            } else if t >= 1.5 {
                e.moveStep += 1
                e.fireAcc = 0
                e.burstLeft = 0
                if e.moveStep >= slams { return true }
            }
            return false
        case .knellWave:
            let n = p2 ? 6 : 4
            if e.bossStep(every: 0.42, count: n) {
                fan(e.pos, angle: aim + (e.moveStep % 2 == 0 ? 0.07 : -0.07), count: 11, spread: 1.5, speed: 165, color: col)
                Audio.shared.play(.enemyShoot)
            }
            return e.moveClock > 0.42 * Double(n) + 0.4
        case .graveCall:
            if e.bossStep(every: 1, count: 1) { summonWithMarkers(e, ids: bd.minions, count: p2 ? 4 : 3) }
            return e.moveClock > 1.4
        case .requiem:
            // Rings form at the room's edge and close in; one gap per ring.
            if e.bossStep(every: 1.4, count: 2) {
                let gap = rnd(0, .pi * 2)
                let n = 34
                for i in 0..<n {
                    let a = CGFloat(i) / CGFloat(n) * .pi * 2
                    if angleDiff(a, gap) < 0.4 { continue }
                    let r = min(290, rayLength(from: e.pos, angle: a, max: 300) - 14)
                    if r < 110 { continue }
                    let b = enemyBullet(e.pos + CGPoint.polar(a, r), a + .pi, speed: 82, color: 0xc8fff0, size: 4)
                    b.life = 7
                }
                pulse(at: e.pos, color: col, scale: 9, duration: 0.7)
                Audio.shared.play(.door, volume: 0.7)
            }
            return e.moveClock > 4.0

        // MARK: Bramble Colossus phase 2
        case .thornBloom:
            if e.bossStep(every: 0.35, count: 3) {
                let k = e.moveStep - 1
                let radius = 70 + 62 * CGFloat(k)
                let n = 6 + 4 * k
                let off = rnd(0, 1)
                for i in 0..<n {
                    let p = e.pos + CGPoint.polar(off + CGFloat(i) / CGFloat(n) * .pi * 2, radius)
                    if !level.solidAt(p) { spawnHazard(at: p, radius: 24, delay: 0.75, damage: 1, color: 0x9aff5a) }
                }
            }
            return e.moveClock > 2.0

        // MARK: Frost Matriarch phase 2
        case .blizzard:
            if e.moveStep == 0 {
                e.moveStep = 1
                e.lockedAngle = -.pi / 2 + rnd(-0.45, 0.45)
                hud.toast("Blizzard!", color: UIColor(hex: 0x8fe8ff), small: true)
            }
            e.fireAcc += dt
            let r = e.room
            while e.fireAcc >= 0.075 {
                e.fireAcc -= 0.075
                let x = (CGFloat(r.x0) + 1.5 + rnd(0, CGFloat(r.w) - 3)) * K.tile
                let y = (CGFloat(r.y0 + r.h) - 1.6) * K.tile
                let b = enemyBullet(CGPoint(x: x, y: y), e.lockedAngle + rnd(-0.06, 0.06), speed: rnd(115, 150), color: 0xe8f8ff, size: 3)
                b.life = 6
            }
            return e.moveClock > 3.0

        // MARK: The Rimeheart
        case .crystalLance:
            let n = p2 ? 3 : 2
            if e.bossStep(every: 1.0, count: n) {
                let spin: CGFloat = p2 ? (e.moveStep % 2 == 0 ? 0.3 : -0.3) : 0
                for k in -1...1 {
                    spawnBeam(owner: e, from: e.pos, angle: aim + CGFloat(k) * 0.55, spin: spin, warn: 0.8, fire: 0.45, width: 14, color: col)
                }
            }
            return e.moveClock > 1.0 * Double(n) + 1.3
        case .iceWall:
            if e.bossStep(every: 0.85, count: 3) {
                let d = CGPoint.polar(aim)
                let side = CGPoint(x: -d.y, y: d.x)
                let gap = Int.random(in: 3...10)
                for i in 0..<15 where i != gap && i != gap + 1 {
                    let p = e.pos + side * ((CGFloat(i) - 7) * 20) + d * 24
                    if level.solidAt(p) { continue }
                    enemyBullet(p, aim, speed: 120, color: col, size: 3)
                }
                Audio.shared.play(.enemyShoot)
            }
            return e.moveClock > 3.0
        case .shatterField:
            let n = p2 ? 9 : 7
            if e.bossStep(every: 0.12, count: n) {
                let spot = e.moveStep == 1 ? player.pos : player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(40, 100))
                if !level.solidAt(spot) { spawnShardHazard(at: spot, radius: 32, delay: 0.95, shards: 6, color: col) }
            }
            return e.moveClock > 2.2
        case .frostCore:
            if e.moveStep == 0 {
                e.moveStep = 1
                let base = aim + .pi / 2
                let dir: CGFloat = Bool.random() ? 1 : -1
                spawnBeam(owner: e, from: e.pos, angle: base, spin: 0.75 * dir, warn: 1.1, fire: 3.2, width: 14, color: col)
                spawnBeam(owner: e, from: e.pos, angle: base + .pi, spin: 0.75 * dir, warn: 1.1, fire: 3.2, width: 14, color: col)
                pulse(at: e.pos, color: col, scale: 6, duration: 0.5)
                hud.toast("The core is exposed!", color: UIColor(hex: col), small: true)
            }
            e.fireAcc += dt
            if e.fireAcc >= 1.0 {
                e.fireAcc = 0
                ring(e.pos, count: 12, speed: 115, color: 0xc8f4ff, offset: rnd(0, 1))
            }
            return e.moveClock > 4.5

        // MARK: Cinder Tyrant phase 2
        case .eruption:
            if e.moveStep == 0 { e.lockedAngle = rnd(0, .pi / 2) }
            if e.bossStep(every: 0.12, count: 12) {
                let k = e.moveStep - 1
                let set = k / 6
                let d = 54 + CGFloat(k % 6) * 44
                for j in 0..<4 {
                    let p = e.pos + CGPoint.polar(e.lockedAngle + CGFloat(set) * .pi / 4 + CGFloat(j) * .pi / 2, d)
                    if !level.solidAt(p) { spawnHazard(at: p, radius: 26, delay: 0.6, damage: 1, color: 0xff6a2a) }
                }
                if k % 6 == 0 { shake(5) }
            }
            return e.moveClock > 2.4

        // MARK: Old Crucible
        case .slagLob:
            let n = p2 ? 3 : 2
            if e.bossStep(every: 0.65, count: n) {
                for i in 0..<5 {
                    let spot = i == 0 ? player.pos : player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(50, 110))
                    lob(from: e.pos + CGPoint(x: 0, y: 30), to: spot, duration: 1.0, radius: 32, color: 0xff7a2a, puddle: 0xff7a2a)
                }
                Audio.shared.play(.enemyShoot)
            }
            return e.moveClock > 0.65 * Double(n) + 1.2
        case .bellows:
            if e.bossStep(every: 0.3, count: p2 ? 5 : 4) {
                for _ in 0..<12 {
                    enemyBullet(e.pos, aim + rnd(-0.45, 0.45), speed: rnd(150, 260), color: 0xff8a2a, size: 2)
                }
                Audio.shared.play(.explode, volume: 0.3)
            }
            return e.moveClock > 1.7
        case .emberRain:
            if e.bossStep(every: 0.12, count: p2 ? 14 : 10) {
                let spot = e.moveStep % 3 == 1 ? player.pos : player.pos + CGPoint.polar(rnd(0, .pi * 2), rnd(30, 160))
                if !level.solidAt(spot) { lob(from: e.pos + CGPoint(x: 0, y: 34), to: spot, duration: 1.1, radius: 28, color: 0xffd23a) }
            }
            return e.moveClock > 2.6
        case .moltenPour:
            if e.moveStep == 0 {
                e.moveStep = 1
                hud.toast("The Crucible overflows!", color: UIColor(hex: 0xff7a2a), small: true)
            }
            e.fireAcc += dt
            while e.fireAcc >= 0.13 {
                e.fireAcc -= 0.13
                let a = e.lockedAngle + CGFloat(e.moveClock) * 1.7
                let spot = e.pos + CGPoint.polar(a, rnd(110, 190))
                if !level.solidAt(spot) { lob(from: e.pos + CGPoint(x: 0, y: 30), to: spot, duration: 0.8, radius: 26, color: 0xff7a2a, puddle: 0xff7a2a) }
            }
            e.ambient += dt
            if e.ambient > 0.9 {
                e.ambient = 0
                ring(e.pos, count: 10, speed: 125, color: col, offset: rnd(0, 1))
            }
            return e.moveClock > 2.8

        // MARK: The Primordial phase 2
        case .riftBeams:
            if e.moveStep == 0 {
                e.moveStep = 1
                let dir: CGFloat = Bool.random() ? 1 : -1
                for i in 0..<3 {
                    let start = aim + dir * .pi / 3 + CGFloat(i) * 2 * .pi / 3
                    spawnBeam(owner: e, from: e.pos, angle: start, spin: -dir * 0.8, warn: 1.0, fire: 3.4, width: 12, color: 0xff5ad8)
                }
                pulse(at: e.pos, color: 0xff5ad8, scale: 7, duration: 0.6)
            }
            return e.moveClock > 4.6

        default:
            return true
        }
    }
}
