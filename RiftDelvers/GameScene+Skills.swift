import SpriteKit

extension GameScene {
    // MARK: - Skills

    func useSkill() {
        let p = player!
        guard p.skillCD <= 0, !gameOver else { return }
        let lvl2 = state.skillLevel > 1
        var cd = state.hero.cooldown * (state.has(.focus) ? 0.75 : 1)
        if lvl2 && state.hero.skill == .shadowstep { cd *= 0.6 }
        p.skillCD = cd
        p.skillCDMax = cd
        Audio.shared.play(.skill)
        switch state.hero.skill {
        case .aegis:
            p.aegis = lvl2 ? 5 : 3.5
            p.bubble.setScale(0.3)
            p.bubble.run(.scale(to: 1, duration: 0.15))
            heroShockRing("aegis", bands: HeroFX.aegisBands, at: p.pos + CGPoint(x: 0, y: 4), toRadius: 70, duration: 0.3)
            heroSparks(at: p.pos + CGPoint(x: 0, y: 4), colors: [0xfff0a0, 0xf2c94c], count: 10, speed: 150, life: 0.3)
        case .shadowstep:
            let dir = moveVec.length > 0.2 ? moveVec.normalized : CGPoint.polar(p.aim)
            p.dashDir = dir
            p.dashTime = 0.18
            p.critShots = lvl2 ? 5 : 3
            p.afterimageClock = 1
            for i in 0..<5 { heroDust(at: p.pos + CGPoint(x: rnd(-10, 10), y: rnd(-10, 4)), delay: Double(i) * 0.02, color: 0x6a3ab0) }
            heroSparks(at: p.pos + CGPoint(x: 0, y: 6), colors: [0xb07dff, 0xe0ccff], count: 8, speed: 110, life: 0.3)
        case .flameNova:
            let rings = lvl2 ? 2 : 1
            for r in 0..<rings {
                after(Double(r) * 0.18) { [weak self] in
                    guard let self else { return }
                    for i in 0..<24 {
                        let a = CGFloat(i) / 24 * .pi * 2 + CGFloat(r) * 0.13
                        let b = self.makeBullet(at: self.player.pos, angle: a, speed: 380, damage: self.scaledDamage(lvl2 ? 6 : 4),
                                                friendly: true, color: 0xff7a2a, size: 4)
                        b.effect = .burn
                        b.pierce = 1
                        b.life = 1.0
                    }
                    let c = self.player.pos + CGPoint(x: 0, y: 4)
                    self.heroShockRing("nova", bands: HeroFX.novaBands, at: c, toRadius: 150, duration: 0.4)
                    self.heroSparks(at: c, colors: [0xffe066, 0xff9a2a, 0xd8402a], count: 18, speed: 260, life: 0.45, rise: 10)
                }
            }
            heroGlowFlash(at: p.pos + CGPoint(x: 0, y: 4), color: 0xff7a2a, size: 150, duration: 0.3)
            explode(at: p.pos, radius: 60, damage: 0, friendly: true, color: 0xff7a2a)
        case .sentry:
            let count = lvl2 ? 2 : 1
            for i in 0..<count {
                let off = count == 1 ? CGPoint.zero : CGPoint(x: i == 0 ? -22 : 22, y: 0)
                let s = Sentry(at: p.pos + off, life: 10, fireRate: lvl2 ? 0.2 : 0.3)
                let tex = HeroFX.turretTexture
                s.node.texture = tex
                s.node.size = CGSize(width: tex.size().width * K.px, height: tex.size().height * K.px)
                let sh = pixelSprite(PixelArt.shadow)
                sh.position = CGPoint(x: 0, y: -11)
                sh.zPosition = -1
                s.node.addChild(sh)
                s.node.setScale(0.1)
                s.node.run(.scale(to: 1, duration: 0.15))
                world.addChild(s.node)
                sentries.append(s)
                for _ in 0..<4 { heroDust(at: s.pos + CGPoint(x: rnd(-12, 12), y: rnd(-12, -6))) }
            }
        case .frenzy:
            p.frenzy = lvl2 ? 7 : 5
            if lvl2 { state.hp = min(state.maxHP, state.hp + 1) }
            burst(at: p.pos, color: UIColor(hex: 0xd82a3a), count: 16, speed: 160)
            heroShockRing("frenzy", bands: HeroFX.frenzyBands, at: p.pos + CGPoint(x: 0, y: 4), toRadius: 60, duration: 0.28)
            heroGlowFlash(at: p.pos + CGPoint(x: 0, y: 4), color: 0xff3030, size: 110, duration: 0.3)
        case .chrono:
            chrono = lvl2 ? 6 : 4
            if chronoTint == nil {
                let tint = SKSpriteNode(color: UIColor(hex: 0x5ae0ff, alpha: 0.12), size: CGSize(width: 4000, height: 4000))
                tint.zPosition = -10
                tint.alpha = 0
                tint.run(.fadeIn(withDuration: 0.2))
                hud.addChild(tint)
                chronoTint = tint
            }
            let c = p.pos + CGPoint(x: 0, y: 4)
            heroShockRing("chrono", bands: HeroFX.chronoBands, at: c, toRadius: 420, duration: 0.6, additive: true)
            heroShockRing("chrono", bands: HeroFX.chronoBands, at: c, toRadius: 260, duration: 0.5, delay: 0.1, additive: true)
            heroGlowFlash(at: c, color: 0x5ae0ff, size: 120, duration: 0.35)
            p.showChronoDial()
        }
        skillBlessings()
    }

    /// Firestarter and Cryo Core ride on every skill use.
    private func skillBlessings() {
        let p = player!
        if state.has(.firestarter) {
            for e in enemies where e.active && e.pos.dist(p.pos) < 170 { e.burn = 3 }
            burst(at: p.pos, color: UIColor(hex: 0xff8a2a), count: 16, speed: 200)
        }
        if state.has(.cryoCore) {
            for e in enemies where e.active && e.room === currentRoom { e.freeze = 2.5 }
            burst(at: p.pos, color: UIColor(hex: 0x9ad0ff), count: 20, speed: 260)
        }
    }

    func updateSentries(_ dt: TimeInterval) {
        updateHeroFX(dt)
        for s in sentries {
            s.life -= dt
            s.cooldown -= dt
            if s.cooldown <= 0 {
                var best: Enemy?
                var bd: CGFloat = 420
                for e in enemies where e.active {
                    let d = e.pos.dist(s.pos)
                    if d < bd && lineOfSight(s.pos, e.pos) { bd = d; best = e }
                }
                if let e = best {
                    s.cooldown = s.fireRate
                    let a = (e.pos - s.pos).angle
                    makeBullet(at: s.pos + CGPoint(x: 0, y: 6), angle: a, speed: 560, damage: scaledDamage(3), friendly: true, color: 0x7ef0ff, size: 2)
                    s.node.xScale = cos(a) < 0 ? -1 : 1
                    sentryMuzzleFlash(s, angle: a)
                }
            }
            if s.life <= 0 {
                burst(at: s.pos, color: UIColor(hex: 0xe39b3a), count: 8, speed: 90)
                heroDust(at: s.pos)
                s.node.removeFromParent()
            } else if s.life < 2 {
                s.node.alpha = Int(s.life * 10) % 2 == 0 ? 0.5 : 1
            }
        }
        sentries.removeAll { $0.life <= 0 }
    }
}

extension GameScene {
    /// Called once at the end of didMove: hero systems hook in here.
    func setupHeroExtras() {}
    /// Called every frame (not while a modal is open), after updatePickups.
    func updateHeroExtras(_ dt: TimeInterval) {}
    /// Return true to cancel an incoming hit entirely (hero defensive skills). Runs after the i-frame checks.
    func heroAbsorbsHit(_ amount: Int) -> Bool { false }
    /// Called after the player takes a hit: `toHP` is what got past armor (0 = armor only).
    func playerWasHurt(_ amount: Int, toHP: Int) {}
}
