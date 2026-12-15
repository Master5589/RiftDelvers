import SpriteKit

extension GameScene {
    // MARK: - Room setup

    func populateRooms() {
        for r in level.rooms {
            switch r.type {
            case .start:
                r.cleared = true
                if state.mode == .genesis { placeMentor(r) }
            case .treasure:
                r.cleared = true
                addInteractable(.weaponChest, at: r.center)
            case .shop:
                r.cleared = true
                placeShop(r)
            case .shrine:
                r.cleared = true
                addInteractable(.shrine, at: r.center)
            case .portal:
                r.cleared = true
                addInteractable(.portal, at: r.center)
            case .combat, .boss:
                break
            }
        }
    }

    private func npc(_ name: String, palette: [Character: UInt32], line: String, at p: CGPoint) {
        let s = pixelSprite(PixelArt.texture("npc_\(name)", Sprites.mage, palette), scale: 1.2)
        s.position = p
        s.zPosition = entityZ(p.y)
        s.run(.repeatForever(.sequence([.scaleY(to: 0.95, duration: 0.6), .scaleY(to: 1, duration: 0.6)])))
        world.addChild(s)
        let shadow = pixelSprite(PixelArt.shadow, scale: 1.3)
        shadow.position = p + CGPoint(x: 0, y: -16)
        shadow.zPosition = 3
        world.addChild(shadow)
        let label = TextNode(line, size: 9, color: UIColor(hex: 0xe8e0ff))
        label.position = p + CGPoint(x: 0, y: 30)
        label.zPosition = 400
        world.addChild(label)
    }

    private func placeMentor(_ r: Room) {
        npc("mentor", palette: ["k": 0x10200e, "B": 0x4a6a3a, "b": 0x2e4426, "a": 0xf2c94c, "e": 0xffffff],
            line: Voices.mentor(state), at: r.worldPoint(0.5, 0.86))
        for (i, g) in MentorGood.allCases.enumerated() {
            addInteractable(.mentor(g), at: r.worldPoint(0.2 + 0.2 * CGFloat(i), 0.66))
        }
    }

    private func placeShop(_ r: Room) {
        npc("merchant", palette: ["k": 0x1a1420, "B": 0x8a5a2a, "b": 0x5a3a1a, "a": 0xf5c542, "e": 0xffe066],
            line: Voices.merchant(state), at: r.worldPoint(0.5, 0.84))
        var g = state.rng(2, r.id)
        let sealed = state.sealedWeapons
        let w1 = Weapons.random(depth: state.depth + 3, minRarity: 1, excluding: sealed, using: &g)
        var w2 = Weapons.random(depth: state.depth, excluding: sealed, using: &g)
        if w2.id == w1.id { w2 = Weapons.random(depth: state.depth + 2, excluding: sealed, using: &g) }
        let goods: [ShopGood] = [.weapon(w1), .weapon(w2), .potion, .energyPotion]
        for (i, g) in goods.enumerated() {
            let price: Int
            switch g {
            case .weapon(let w): price = Int((Double(w.price) * state.dailyRule.priceCut).rounded())
            case .potion: price = Int((15 * state.dailyRule.priceCut).rounded())
            case .energyPotion: price = Int((10 * state.dailyRule.priceCut).rounded())
            }
            addInteractable(.shop(g, price), at: r.worldPoint(0.2 + 0.2 * CGFloat(i), 0.5))
        }
    }

    func buildCrates() {
        for y in 0..<level.h {
            for x in 0..<level.w where level.tile(x, y) == .crate {
                let s = pixelSprite(Tex.crate)
                s.position = level.center(x, y)
                s.zPosition = entityZ(s.position.y)
                world.addChild(s)
                crates[level.idx(x, y)] = (s, 6)
            }
        }
    }

    func damageCrate(_ x: Int, _ y: Int, _ dmg: Int) {
        let i = level.idx(x, y)
        guard var c = crates[i] else { return }
        c.hp -= dmg
        if c.hp <= 0 {
            crates[i] = nil
            level.set(x, y, .floor)
            c.node.removeFromParent()
            burst(at: level.center(x, y), color: UIColor(hex: 0xa0683a), count: 10, speed: 120, size: 5)
            Audio.shared.play(.hit)
            if let d = state.crateDrop(tile: i) { dropPickup(d.coin ? .coin : .energy, value: d.value, at: level.center(x, y)) }
        } else {
            crates[i] = c
            c.node.run(.sequence([.moveBy(x: 2, y: 0, duration: 0.03), .moveBy(x: -2, y: 0, duration: 0.03)]))
        }
    }

    // MARK: - Encounters

    func checkRooms() {
        let (tx, ty) = level.tileCoord(player.pos)
        let room = level.room(at: player.pos)
        if room !== currentRoom {
            currentRoom = room
            if let r = room, !r.visited {
                r.visited = true
                if !r.isCombat { r.cleared = true }
            }
            hud.minimap.update(level, current: room)
        }
        if let r = room, encounter == nil, !r.cleared, r.isCombat, r.containsInner(tx, ty) {
            startEncounter(r)
        }
    }

    private func startEncounter(_ r: Room) {
        encounter = r
        r.tookDamage = false
        lockDoors(r)
        if r.type == .boss {
            spawnBoss(r)
        } else {
            var g = state.rng(4, r.id)
            r.wavesLeft = r.breach?.waves ?? 2 + (state.depth >= 5 ? 1 : 0) + Int.random(in: 0...1, using: &g)
            spawnWave(r)
        }
    }

    func updateEncounter() {
        guard let r = encounter, r.type != .boss else { return }
        if !enemies.contains(where: { !$0.dead && $0.room === r }) {
            if r.wavesLeft > 0 { spawnWave(r) } else { clearRoom(r) }
        }
    }

    private func spawnWave(_ r: Room) {
        r.wavesLeft -= 1
        let d = state.depth
        // on the daily run every player meets the same foes in each wave (where they appear still varies)
        var g = state.rng(5, r.id, r.wavesLeft)
        let count = min(10, 3 + d / 3 + Int.random(in: 0...2, using: &g))
        // most breaches fill with foes from the rift itself (see BreachKind)
        let pool = Enemies.pool(biome: r.breach?.riftFoes == true ? Biome.rift : state.biome)
        let eliteChance = (0.05 + 0.012 * Double(d) + (state.mode == .genesis ? 0.05 : 0)) * state.eliteBoost * state.dailyRule.eliteBoost
            * (r.breach?.eliteBoost ?? 1)
        for _ in 0..<count {
            let pos = level.randomFloor(in: r, awayFrom: player.pos, minDist: 130, using: &g)
            let def = pool.randomElement(using: &g)!
            let elite = Double.random(in: 0..<1, using: &g) < eliteChance
            spawnEnemy(def, at: pos, room: r, elite: elite).lootRoll = g.next()
        }
    }

    @discardableResult
    func spawnEnemy(_ def: EnemyDef, at p: CGPoint, room: Room, elite: Bool) -> Enemy {
        let hpScale = (1 + 0.13 * Double(state.depth) + (state.mode == .genesis ? 0.15 : 0)) * state.foeHP
        let e = Enemy(def: def, room: room, at: p, hpScale: hpScale, elite: elite)
        world.addChild(e.node)
        enemies.append(e)
        enemySpawned(e)
        let mark = pixelSprite(PixelArt.ring(radius: 12, thickness: 1, color: elite ? 0xffd23a : 0xc77dff))
        mark.position = p + CGPoint(x: 0, y: -8)
        mark.zPosition = 4
        mark.xScale = 0.2
        mark.yScale = 0.1
        mark.run(.sequence([.group([.scaleX(to: 1.3, duration: 0.5), .scaleY(to: 0.6, duration: 0.5)]), .fadeOut(withDuration: 0.4), .removeFromParent()]))
        world.addChild(mark)
        return e
    }

    private func spawnBoss(_ r: Room) {
        let bd = state.boss
        hud.banner(bd.name, sub: bd.title, color: UIColor(hex: 0xff5a5a))
        Audio.shared.play(.roar)
        shake(12)
        let e = Enemy(def: Enemies.get(bd.minions[0]), boss: bd, room: r, at: r.worldPoint(0.5, 0.62),
                      hpScale: (state.mode == .genesis ? 1.25 : 1) * state.foeHP, elite: false)
        e.spawnTimer = 1.5
        world.addChild(e.node)
        enemies.append(e)
        bossEnemy = e
        hud.showBoss(bd.name)
    }

    func clearRoom(_ r: Room) {
        r.cleared = true
        encounter = nil
        unlockDoors()
        Audio.shared.play(.door)
        for p in pickups { p.magnet = true }
        if r.type == .combat && state.rewardChest(room: r.id) {
            addInteractable(state.dailyRule == .armory ? .weaponChest : .rewardChest, at: r.center)
        }
        if !r.tookDamage { trialProgress(.untouchable, 1) }
        riftRoomCleared(r)
        if state.has(.feast) && r.isCombat && state.hp < state.maxHP {
            state.hp += 1
            hud.toast("+1 HP", color: UIColor(hex: 0xe0384a), small: true)
        }
        hud.minimap.update(level, current: currentRoom)
    }

    private func lockDoors(_ r: Room) {
        for (x, y) in r.doors {
            level.set(x, y, .door)
            let d = pixelSprite(PixelArt.door)
            d.position = level.center(x, y)
            d.zPosition = 8
            d.yScale = 0.1
            d.run(.scaleY(to: 1, duration: 0.15))
            world.addChild(d)
            doorNodes.append(d)
        }
        Audio.shared.play(.door)
    }

    private func unlockDoors() {
        for d in doorNodes {
            let (x, y) = level.tileCoord(d.position)
            level.set(x, y, .floor)
            d.run(.sequence([.scaleY(to: 0.05, duration: 0.15), .removeFromParent()]))
        }
        doorNodes.removeAll()
    }

    // MARK: - Death & loot

    func killEnemy(_ e: Enemy) {
        guard !e.dead else { return }
        e.dead = true
        e.sniperLine?.removeFromParent()
        e.sniperLine = nil
        burst(at: e.pos, color: UIColor(hex: e.def.palette["B"] ?? 0xffffff), count: e.isBoss ? 30 : 10, speed: 140, size: 5)
        for i in 0..<4 {
            let puff = pixelSprite(PixelArt.disc(radius: 5, color: 0xcfc8dc, alpha: 0.6))
            puff.position = e.pos + CGPoint.polar(CGFloat(i) * .pi / 2 + rnd(0, 0.6), 8)
            puff.zPosition = 245
            puff.setScale(0.5)
            puff.run(.sequence([.group([.scale(to: 1.6, duration: 0.4), .fadeOut(withDuration: 0.4),
                                        .moveBy(x: 0, y: 10, duration: 0.4)]), .removeFromParent()]))
            world.addChild(puff)
        }
        let pop = pixelSprite(PixelArt.ring(radius: 10, thickness: 2, color: 0xffffff))
        pop.position = e.pos
        pop.zPosition = 246
        pop.setScale(0.4)
        pop.run(.sequence([.group([.scale(to: 1.4, duration: 0.18), .fadeOut(withDuration: 0.18)]), .removeFromParent()]))
        world.addChild(pop)
        if e.isBoss {
            bossDefeated(e)
            return
        }
        Audio.shared.play(.death, volume: 0.7)
        state.kills += 1
        trialProgress(.slayer, 1)
        if e.elite {
            freeze(0.05, shake: 6)
            state.elites += 1
            trialProgress(.elites, 1)
        }

        let drops = state.enemyDrops(roll: e.lootRoll, elite: e.elite)
        for _ in 0..<drops.coins { dropPickup(.coin, value: 1, at: e.pos) }
        for _ in 0..<drops.energy { dropPickup(.energy, value: 3, at: e.pos) }
        if drops.health > 0 { dropPickup(.health, value: 2, at: e.pos) }

        if e.def.deathRing > 0 {
            ring(e.pos, count: e.def.deathRing, speed: 130, color: e.def.bulletColor, offset: rnd(0, 1))
        }
        enemyDied(e)
        if state.has(.volatile) { explode(at: e.pos, radius: 54, damage: scaledDamage(4), friendly: true, color: 0xff6a2a) }
        if e.burn > 0 {
            if state.has(.cauterize) && chance(0.15) && state.hp < state.maxHP {
                state.hp += 1
                hud.toast("+1 HP", color: UIColor(hex: 0xff6a4a), small: true)
            }
            if state.has(.emberEngine) { player.skillCD = max(0, player.skillCD - 1) }
        }
        if state.has(.dynamo) {
            state.energy = min(state.maxEnergy, state.energy + 3)
            player.skillCD = max(0, player.skillCD - player.skillCDMax * 0.08)
        }
        if state.has(.wildfire) {
            for o in enemies where o.active && o.pos.dist(e.pos) < 90 { o.burn = 3 }
            burst(at: e.pos, color: UIColor(hex: 0xffc04a), count: 12, speed: 150)
        }
        if state.has(.bloodthirst) && chance(0.05) {
            state.hp = min(state.maxHP, state.hp + 1)
            hud.toast("+1 HP", color: UIColor(hex: 0xe0384a), small: true)
        }
    }

    private func bossDefeated(_ e: Enemy) {
        freeze(0.12, shake: 14)
        state.bossesKilled += 1
        state.kills += 1
        bossEnemy = nil
        hud.hideBoss()
        Haptics.big()
        for m in enemies where !m.dead && m !== e {
            m.dead = true
            burst(at: m.pos, color: .white, count: 6, speed: 80)
        }
        for b in projectiles where !b.friendly { b.dead = true }
        for h in hazards { h.dead = true; h.node.removeFromParent() }
        hazards.removeAll()
        let pos = e.pos
        let room = e.room
        for i in 0..<7 {
            after(Double(i) * 0.14) { [weak self] in
                guard let self else { return }
                let p = pos + CGPoint(x: rnd(-50, 50), y: rnd(-50, 50))
                self.burst(at: p, color: UIColor(hex: e.bulletColor), count: 14, speed: 200, size: 6)
                self.shake(10)
                Audio.shared.play(.explode)
            }
        }
        after(1.1) { [weak self] in
            guard let self else { return }
            self.clearRoom(room)
            for _ in 0..<18 { self.dropPickup(.coin, value: 1, at: pos) }
            for _ in 0..<10 { self.dropPickup(.energy, value: 4, at: pos) }
            self.dropPickup(.health, value: 2, at: pos)
            for p in self.pickups { p.magnet = true }
            self.addInteractable(.bossChest, at: room.worldPoint(0.5, 0.42))
            self.addInteractable(.portal, at: room.worldPoint(0.5, 0.72))
            self.hud.banner("BOSS DEFEATED", sub: e.boss?.name ?? "", color: UIColor(hex: 0xf2c94c))
            if self.state.mode == .adventure && !self.state.isFinalFloor {
                self.after(2.2) { [weak self] in self?.presentBuffChoice() }
            }
        }
    }

    func dropPickup(_ kind: Pickup.Kind, value: Int, at p: CGPoint) {
        let pk = Pickup(kind: kind, value: value, at: p)
        world.addChild(pk.node)
        pickups.append(pk)
    }

    func updatePickups(_ dt: TimeInterval) {
        let range: CGFloat = state.has(.magnet) ? 200 : 64
        let cdt = CGFloat(dt)
        for pk in pickups where !pk.dead {
            pk.age += dt
            let toP = player.pos - pk.pos
            let d = toP.length
            let wanted = pk.kind != .health || state.hp < state.maxHP
            let attract = wanted && pk.age > 0.45 && !gameOver && (pk.magnet || pk.kind == .energy || d < range)
            if attract {
                pk.vel = toP.normalized * min(700, 240 + CGFloat(pk.age) * 320)
                pk.pos += pk.vel * cdt
            } else {
                pk.vel = pk.vel * max(0, 1 - 5 * cdt)
                level.move(&pk.pos, radius: 4, by: pk.vel * cdt)
            }
            pk.node.position = pk.pos
            if wanted && d < 18 && pk.age > 0.3 && !gameOver { collect(pk) }
        }
        pickups.removeAll { pk in
            if pk.dead { pk.node.removeFromParent(); return true }
            return false
        }
    }

    private func collect(_ pk: Pickup) {
        pk.dead = true
        switch pk.kind {
        case .coin:
            state.gold += pk.value
            trialProgress(.collector, pk.value)
            if state.has(.bloodMoney) {
                state.bloodMoneyGold += pk.value
                if state.bloodMoneyGold >= 20 {
                    state.bloodMoneyGold -= 20
                    if state.hp < state.maxHP {
                        state.hp += 1
                        hud.toast("+1 HP", color: UIColor(hex: 0xe0a040), small: true)
                    }
                }
            }
            Audio.shared.play(.coin, volume: 0.6)
        case .energy:
            state.energy = min(state.maxEnergy, state.energy + (state.has(.overclock) ? pk.value * 3 / 2 : pk.value))
            Audio.shared.play(.energy, volume: 0.4)
        case .health:
            state.hp = min(state.maxHP, state.hp + pk.value)
            hud.toast("+\(pk.value) HP", color: UIColor(hex: 0xe0384a), small: true)
            Audio.shared.play(.heal)
        }
    }

    // MARK: - Interactables

    @discardableResult
    func addInteractable(_ kind: InteractKind, at p: CGPoint) -> Interactable {
        let it = Interactable(kind: kind, at: p)
        buildVisual(it)
        world.addChild(it.node)
        interactables.append(it)
        return it
    }

    private func buildVisual(_ it: Interactable) {
        for c in it.node.children where c !== it.prompt { c.removeFromParent() }
        it.sprite = nil
        func priceTag(_ text: String) {
            let t = TextNode(text, size: 10, color: UIColor(hex: 0xf5c542))
            t.position = CGPoint(x: 0, y: -24)
            t.zPosition = 2
            it.node.addChild(t)
        }
        switch it.kind {
        case .weaponChest, .rewardChest, .bossChest:
            let k: Int
            switch it.kind { case .weaponChest: k = 0; case .rewardChest: k = 1; default: k = 2 }
            let s = pixelSprite(Tex.chest(k, open: it.used), scale: k == 2 ? 1.5 : 1.2)
            it.node.addChild(s)
            it.sprite = s
        case .weapon(let w):
            let glow = pixelSprite(PixelArt.disc(radius: 9, color: K.rarityColors[w.rarity], alpha: 0.35))
            glow.yScale = 0.45
            glow.position = CGPoint(x: 0, y: -12)
            it.node.addChild(glow)
            let s = pixelSprite(w.texture)
            s.zRotation = 0.35
            s.run(.repeatForever(.sequence([.moveBy(x: 0, y: 4, duration: 0.6), .moveBy(x: 0, y: -4, duration: 0.6)])))
            it.node.addChild(s)
            it.sprite = s
            it.reach = 40
        case .shop(let good, let price):
            let ped = pixelSprite(Tex.pedestal)
            ped.position = CGPoint(x: 0, y: -6)
            it.node.addChild(ped)
            let tex: SKTexture
            switch good {
            case .weapon(let w): tex = w.texture
            case .potion: tex = Tex.potion
            case .energyPotion: tex = Tex.energyPotion
            }
            let s = pixelSprite(tex)
            s.position = CGPoint(x: 0, y: 18)
            s.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.7), .moveBy(x: 0, y: -3, duration: 0.7)])))
            it.node.addChild(s)
            priceTag("\(price)g")
            it.reach = 40
        case .mentor(let g):
            let ped = pixelSprite(Tex.pedestal)
            ped.position = CGPoint(x: 0, y: -6)
            it.node.addChild(ped)
            let tex: SKTexture
            switch g {
            case .vitality: tex = Tex.heart
            case .armor: tex = Tex.shield
            case .energy: tex = Tex.bolt
            case .insight: tex = Tex.gem
            }
            let s = pixelSprite(tex, scale: 1.4)
            s.position = CGPoint(x: 0, y: 20)
            s.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 0.7), .moveBy(x: 0, y: -3, duration: 0.7)])))
            it.node.addChild(s)
            priceTag("\(state.mentorPrice(g))g")
            it.reach = 40
        case .riftGate:
            for (i, col) in [UInt32(0x8a1a7a), 0xff5ad8, 0xffc0f0].enumerated() {
                let r = pixelSprite(PixelArt.ring(radius: 13 - i * 4, thickness: 2, color: col), scale: 1.2)
                r.yScale = 1.2 * 0.55
                r.run(.repeatForever(.rotate(byAngle: i % 2 == 0 ? -4 : 5, duration: 1)))
                it.node.addChild(r)
            }
            it.reach = 40
        case .portal:
            for (i, col) in [UInt32(0x5a3ab0), 0x8a5aff, 0xd0b0ff].enumerated() {
                let r = pixelSprite(PixelArt.ring(radius: 16 - i * 4, thickness: 2, color: col), scale: 1.3)
                r.yScale = 1.3 * 0.75
                r.run(.repeatForever(.rotate(byAngle: i % 2 == 0 ? 3 : -4, duration: 1)))
                it.node.addChild(r)
            }
            let core = pixelSprite(PixelArt.disc(radius: 5, color: 0xffffff, alpha: 0.8))
            core.run(.repeatForever(.sequence([.scale(to: 1.4, duration: 0.5), .scale(to: 1, duration: 0.5)])))
            it.node.addChild(core)
            it.reach = 48
        case .shrine:
            let s = pixelSprite(PixelArt.texture("altar", Sprites.altar, ["k": 0x1a1420, "S": 0x6a6680, "s": 0x4a465c, "a": 0xe0384a]), scale: 1.3)
            it.node.addChild(s)
            let g = pixelSprite(PixelArt.texture("altargem", Sprites.gem, ["k": 0x2a0a10, "a": 0xe0384a, "h": 0xffb3bd]), scale: 1.3)
            g.position = CGPoint(x: 0, y: 30)
            g.run(.repeatForever(.sequence([.moveBy(x: 0, y: 5, duration: 0.8), .moveBy(x: 0, y: -5, duration: 0.8)])))
            g.isHidden = it.used
            it.node.addChild(g)
            it.sprite = s
        }
    }

    private func goodName(_ g: ShopGood) -> String {
        switch g {
        case .weapon(let w): return w.name
        case .potion: return "Health Potion (+3 HP)"
        case .energyPotion: return "Energy Potion (+120)"
        }
    }

    private func promptText(_ it: Interactable) -> (String, UIColor) {
        let yes = UIColor.white, no = UIColor(hex: 0xff6a6a)
        switch it.kind {
        case .weaponChest, .rewardChest, .bossChest: return ("Open chest", yes)
        case .weapon(let w):
            let cost = w.energy > 0 ? "  [\(w.energy) energy]" : ""
            return ("\(w.name) · \(K.rarityNames[w.rarity])\(cost)", w.rarityColor)
        case .shop(let g, let price): return ("Buy \(goodName(g)) - \(price)g", state.gold >= price ? yes : no)
        case .mentor(let g):
            let price = state.mentorPrice(g)
            return ("Train: \(g.name) - \(price)g", state.gold >= price ? yes : no)
        case .portal: return (state.isFinalFloor ? "Step into the light" : "Enter the portal", UIColor(hex: 0xd0b0ff))
        case .riftGate: return ("Step through the rift gate", UIColor(hex: 0xff8ae8))
        case .shrine: return ("Offer 2 HP for a blessing", UIColor(hex: 0xff8a9a))
        }
    }

    func updateInteractables() {
        var best: Interactable?
        var bd = CGFloat.greatestFiniteMagnitude
        // gates sleep during a fight, so attacking near one doesn't step through it
        for it in interactables where !it.used && !(it.isGate && encounter != nil) {
            let d = it.pos.dist(player.pos)
            if d < it.reach && d < bd { bd = d; best = it }
        }
        if best !== nearby { nearby?.prompt.isHidden = true }
        nearby = best
        if let b = best {
            let (t, c) = promptText(b)
            b.prompt.text = t
            b.prompt.color = c
            b.prompt.isHidden = false
        }
        hud.attackButton.setInteract(nearby != nil)
    }

    private func removeInteractable(_ it: Interactable) {
        it.used = true
        it.node.removeFromParent()
        interactables.removeAll { $0 === it }
    }

    func interact(_ it: Interactable) {
        it.prompt.isHidden = true
        switch it.kind {
        case .weaponChest, .bossChest:
            let boss: Bool
            if case .bossChest = it.kind { boss = true } else { boss = false }
            it.used = true
            it.sprite?.texture = Tex.chest(boss ? 2 : 0, open: true)
            Audio.shared.play(.chest)
            var g = state.rng(3, level.room(at: it.pos)?.id ?? 0)
            let w = Weapons.random(depth: state.depth + (boss ? 5 : 1), minRarity: boss ? 2 : 0, excluding: state.sealedWeapons, using: &g)
            addInteractable(.weapon(w), at: it.pos + CGPoint(x: 0, y: -38))
            burst(at: it.pos, color: UIColor(hex: 0xf2c94c), count: 12, speed: 120)
        case .rewardChest:
            it.used = true
            it.sprite?.texture = Tex.chest(1, open: true)
            Audio.shared.play(.chest)
            let drops = state.rewardChestDrops(room: level.room(at: it.pos)?.id ?? 0)
            for _ in 0..<drops.coins { dropPickup(.coin, value: 1, at: it.pos) }
            for _ in 0..<drops.energy { dropPickup(.energy, value: 4, at: it.pos) }
            if drops.health > 0 { dropPickup(.health, value: 2, at: it.pos) }
            for p in pickups { p.magnet = true }
        case .weapon(let w):
            Codex.discover(w)
            if state.weapons.count < 2 {
                state.weapons.append(w)
                state.slot = state.weapons.count - 1
                removeInteractable(it)
            } else {
                let old = state.weapons[state.slot]
                state.weapons[state.slot] = w
                it.kind = .weapon(old)
                buildVisual(it)
            }
            player.setWeapon(state.weapon)
            player.charge = 0
            Audio.shared.play(.select)
            hud.toast(w.name, color: w.rarityColor)
            if state.weapons.count == 2 {
                let pad = Gamepad.shared.isConnected, keys = Gamepad.shared.prefersKeyboard
                showTip("swap", pad ? "You carry two weapons. Press Y to swap." : keys ? "You carry two weapons. Press Q to swap."
                        : "You carry two weapons. Tap the small button to swap.", target: pad || keys ? nil : .swap)
            }
        case .shop(let good, let price):
            guard state.gold >= price else {
                Audio.shared.play(.error)
                hud.toast("Not enough gold", color: UIColor(hex: 0xff6a6a), small: true)
                return
            }
            state.gold -= price
            Audio.shared.play(.buy)
            switch good {
            case .weapon(let w):
                it.kind = .weapon(w)
                buildVisual(it)
            case .potion:
                state.hp = min(state.maxHP, state.hp + 3)
                hud.toast("+3 HP", color: UIColor(hex: 0xe0384a))
                removeInteractable(it)
            case .energyPotion:
                state.energy = min(state.maxEnergy, state.energy + 120)
                hud.toast("+120 Energy", color: UIColor(hex: 0x4fa8ff))
                removeInteractable(it)
            }
        case .mentor(let g):
            let price = state.mentorPrice(g)
            guard state.gold >= price else {
                Audio.shared.play(.error)
                hud.toast("The Mentor wants \(price) gold", color: UIColor(hex: 0xff6a6a), small: true)
                return
            }
            if g == .insight && Buffs.choices(1, excluding: state.buffs, favored: Buffs.favored(by: state.hero)).isEmpty {
                hud.toast("Nothing left to teach", small: true)
                return
            }
            state.gold -= price
            state.mentorBuys[g.rawValue] += 1
            Audio.shared.play(.buy)
            switch g {
            case .vitality:
                state.maxHP += 2; state.hp += 2
                hud.toast("Max HP +2", color: UIColor(hex: 0xe0384a))
            case .armor:
                state.maxArmor += 1; state.armor += 1
                hud.toast("Max Armor +1", color: UIColor(hex: 0xa9b0c0))
            case .energy:
                state.maxEnergy += 40; state.energy += 40
                hud.toast("Max Energy +40", color: UIColor(hex: 0x4fa8ff))
            case .insight:
                if let b = Buffs.choices(1, excluding: state.buffs, favored: Buffs.favored(by: state.hero)).first {
                    state.addBuff(b.id)
                    hud.toast("Blessing: \(b.name) - \(b.desc)", color: UIColor(hex: b.color))
                }
            }
            if state.skillLevel == 1 && state.mentorUpgrades >= 3 {
                state.skillLevel = 2
                after(0.4) { [weak self] in
                    guard let self else { return }
                    self.hud.banner("SKILL UPGRADED", sub: self.state.hero.skillUpgrade, color: UIColor(hex: 0x7ef0c0))
                    Audio.shared.play(.skill)
                }
            }
            buildVisual(it)
        case .portal:
            enterPortal()
        case .riftGate(let to):
            stepThroughGate(it, to: to)
        case .shrine:
            guard state.hp > 2 else {
                Audio.shared.play(.error)
                hud.toast("You are too weak to offer blood", color: UIColor(hex: 0xff6a6a), small: true)
                return
            }
            var g = state.rng(6, state.buffs.count)
            guard let b = Buffs.choices(1, excluding: state.buffs, favored: Buffs.favored(by: state.hero), using: &g).first else {
                hud.toast("The altar is silent", small: true)
                return
            }
            state.hp -= 2
            it.used = true
            buildVisual(it)
            state.addBuff(b.id)
            Audio.shared.play(.heal)
            shake(5)
            burst(at: it.pos, color: UIColor(hex: 0xe0384a), count: 16, speed: 140)
            hud.toast("Blessing: \(b.name) - \(b.desc)", color: UIColor(hex: b.color))
        }
    }

    // MARK: - Trials (Genesis)

    func trialProgress(_ kind: TrialKind, _ amount: Int) {
        guard state.mode == .genesis, var t = state.trial, t.kind == kind, !t.done, !t.failed else { return }
        t.progress += amount
        if t.progress >= t.goal {
            t.done = true
            state.trialsDone += 1
            state.gold += 25
            let gems = state.paysGems ? Int((4 * Heat.multiplier(state.heat)).rounded()) : 0
            hud.toast("Trial complete! +25 gold" + (gems > 0 ? ", +\(gems) gems" : ""), color: UIColor(hex: 0x7ef0c0))
            Audio.shared.play(.chest)
        }
        state.trial = t
    }

    func updateTrialTimer() {
        guard var t = state.trial, t.kind == .speed, !t.done, !t.failed else { return }
        if floorTime > Double(t.goal) {
            t.failed = true
            state.trial = t
            hud.toast("Trial failed: too slow", color: UIColor(hex: 0xff6a6a), small: true)
        }
    }

    // MARK: - Flow

    func enterPortal() {
        guard !gameOver else { return }
        gameOver = true
        clearInput()
        if let t = state.trial, t.kind == .speed, !t.done, !t.failed { trialProgress(.speed, t.goal) }
        Audio.shared.play(.portal)
        player.node.run(.group([.scale(to: 0, duration: 0.5), .rotate(byAngle: 8, duration: 0.5)]))
        after(0.8) { [weak self] in
            guard let self else { return }
            if self.state.isFinalFloor {
                self.state.floorsCleared += 1
                self.finishRun(victory: true)
                return
            }
            self.state.advance()
            self.goTo(GameScene(size: self.size, state: self.state))
        }
    }

    func playerDied() {
        gameOver = true
        // bank the run now, not after the death animation: force-quitting during "YOU FELL" can't undo it
        let result = RunRecord.finish(state, victory: false)
        clearInput()
        Haptics.big()
        Audio.shared.play(.death)
        shake(16)
        burst(at: player.pos, color: UIColor(hex: 0xe0384a), count: 24, speed: 160, size: 5)
        player.node.run(.group([.rotate(toAngle: .pi / 2, duration: 0.3), .fadeAlpha(to: 0.5, duration: 0.3)]))
        hud.banner("YOU FELL", sub: "\(state.floorName) · \(state.biomeName)", color: UIColor(hex: 0xff5a5a))
        after(2.2) { [weak self] in self?.showResults(result) }
    }

    func finishRun(victory: Bool) {
        showResults(RunRecord.finish(state, victory: victory))
    }

    private func showResults(_ result: RunResult) {
        goTo(ResultScene(size: size, state: state, result: result))
    }

    /// Called once when a floor begins (after the level and HUD exist).
    func startFloor() {
        if state.has(.secondWind) { state.hp = min(state.maxHP, state.hp + 2) }
        state.energy = max(state.energy, state.maxEnergy / 2)
        if state.mode == .genesis { state.trial = Trial.random(depth: state.depth) }
        hud.banner(state.floorName, sub: state.biomeName)
        Audio.shared.play(.portal)
        // Adventure offers a blessing on floors 1 and 3 of each realm and after each boss (plus shrines),
        // so every pick matters and the pool lasts the whole run. The tutorial offers the first one itself,
        // once the controls are learned. `after` waits out a pause menu, so the blessing is never skipped.
        if state.mode == .adventure && tutorialStep == nil && state.offersBlessingOnArrival {
            after(0.6) { [weak self] in self?.presentBuffChoice() }
        }
    }

    // MARK: - Modals

    func showModal(_ o: Overlay) {
        clearInput()
        modal = o
        o.zPosition = 1000
        hud.addChild(o)
        world.isPaused = true
        Audio.shared.duckMusic(true)
    }

    func dismissModal() {
        modal?.removeFromParent()
        modal = nil
        world.isPaused = false
        Audio.shared.duckMusic(false)
    }

    func presentBuffChoice() {
        guard modal == nil, !gameOver else { return }
        var g = state.rng(1, state.buffs.count)
        let choices = Buffs.choices(3, excluding: state.buffs, favored: Buffs.favored(by: state.hero), using: &g)
        guard !choices.isEmpty else { return }
        showModal(BuffChoiceOverlay(size: size, choices: choices, owned: state.buffs) { [weak self] b in
            guard let self else { return }
            self.state.addBuff(b.id)
            self.dismissModal()
            Audio.shared.play(.skill)
            self.hud.toast("Blessing: \(b.name)", color: UIColor(hex: b.color))
        })
    }

    func presentPause(sound: Bool = true) {
        guard modal == nil else { return }
        if sound { Audio.shared.play(.select) }
        showModal(PauseOverlay(size: size, state: state, onResume: { [weak self] in
            self?.dismissModal()
        }, onQuit: { [weak self] in
            self?.dismissModal()
            self?.presentQuitConfirm()
        }))
    }

    private func presentQuitConfirm() {
        let gems = state.gems(victory: false)
        let ranked = state.daily != nil && state.ranked
        showModal(ConfirmOverlay(size: size, title: "QUIT THIS RUN?",
                                 message: (ranked ? "Today's ranked attempt ends here, scoring \(state.score(victory: false))." : "Your run ends here.")
                                    + (state.paysGems ? " You keep the \(gems) gems earned so far." : " Practice and seed runs don't earn gems."),
                                 cancel: "KEEP PLAYING", confirm: "QUIT RUN", onCancel: { [weak self] in
            self?.dismissModal()
            self?.presentPause(sound: false)
        }, onConfirm: { [weak self] in
            guard let self else { return }
            self.dismissModal()
            self.gameOver = true
            self.finishRun(victory: false)
        }))
    }

    // MARK: - Effects

    func burst(at p: CGPoint, color: UIColor, count: Int, speed: CGFloat = 120, size: CGFloat = 4, life: Double = 0.4) {
        for _ in 0..<count {
            let s = SKSpriteNode(color: color, size: CGSize(width: size, height: size))
            s.position = p
            s.zPosition = 250
            let a = rnd(0, .pi * 2)
            let v = rnd(0.3, 1) * speed * CGFloat(life)
            let mv = SKAction.moveBy(x: cos(a) * v, y: sin(a) * v, duration: life)
            mv.timingMode = .easeOut
            s.run(.sequence([.group([mv, .fadeOut(withDuration: life), .scale(to: 0.3, duration: life)]), .removeFromParent()]))
            world.addChild(s)
        }
    }

    func damageNumber(_ v: Int, at p: CGPoint, crit: Bool) {
        let l = TextNode(crit ? "\(v)!" : "\(v)", size: crit ? 15 : 11, color: crit ? UIColor(hex: 0xffe066) : .white)
        l.position = p + CGPoint(x: rnd(-8, 8), y: 16)
        l.zPosition = 300
        l.run(.sequence([.group([.moveBy(x: 0, y: 24, duration: 0.5),
                                 .sequence([.wait(forDuration: 0.3), .fadeOut(withDuration: 0.2)])]),
                         .removeFromParent()]))
        world.addChild(l)
    }
}

extension GameScene {
    /// Called once at the end of didMove, after the floor is built: biome / room systems hook in here.
    func setupWorldExtras() {
        startAmbience()
    }

    /// A few drifting particles per realm (about 15 to 20 on screen): spores in the Crypt, snow in Frost
    /// Hollow, embers in the Forge, bubbles in the Grotto, motes in the Rift. At z 60: over the floor,
    /// under the characters.
    private func startAmbience() {
        let biome = Biome.art(state.biome)
        let (color, alpha, drift): (UInt32, CGFloat, CGPoint) = {
            switch biome {
            case Biome.frost: return (0xffffff, 0.7, CGPoint(x: -18, y: -34))
            case Biome.forge: return (0xff8a2a, 0.8, CGPoint(x: 6, y: 40))
            case Biome.grotto: return (0xb0f4ff, 0.45, CGPoint(x: 0, y: 30))
            case Biome.rift: return (0xd08aff, 0.6, CGPoint(x: 10, y: 14))
            default: return (0xc8e88a, 0.5, CGPoint(x: 8, y: 16))
            }
        }()
        let spawn = SKAction.run { [weak self] in
            guard let self else { return }
            let px: CGFloat = biome == Biome.grotto ? 3 : 2
            let m = SKSpriteNode(color: UIColor(hex: color), size: CGSize(width: px, height: px))
            m.position = self.cam.position + CGPoint(x: rnd(-self.size.width * 0.55, self.size.width * 0.55),
                                                     y: rnd(-self.size.height * 0.55, self.size.height * 0.55))
            m.zPosition = 60
            m.alpha = 0
            let life = Double(rnd(5, 7))
            let sway = SKAction.sequence([.moveBy(x: 6, y: 0, duration: 0.9), .moveBy(x: -6, y: 0, duration: 0.9)])
            m.run(.group([.moveBy(x: drift.x * CGFloat(life), y: drift.y * CGFloat(life), duration: life),
                          .repeatForever(sway),
                          .sequence([.fadeAlpha(to: alpha, duration: 1), .wait(forDuration: life - 2), .fadeOut(withDuration: 1),
                                     .removeFromParent()])]))
            self.world.addChild(m)
        }
        world.run(.repeatForever(.sequence([spawn, .wait(forDuration: 0.33)])), withKey: "ambience")
    }
    /// Called every frame (not while a modal is open), after updatePickups.
    func updateWorldExtras(_ dt: TimeInterval) {
        if state.has(.coldBlood) && state.hp * 2 <= state.maxHP {
            for e in enemies where e.active && e.pos.dist(player.pos) < 130 { e.freeze = max(e.freeze, 0.3) }
        }
        updateRiftMeter(dt)
    }
}
