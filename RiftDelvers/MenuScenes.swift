import SpriteKit

func backdrop(_ scene: SKScene, biome: Int) {
    let cols = Int(scene.size.width / 32) + 2
    let rows = Int(scene.size.height / 32) + 2
    let bg = SKSpriteNode(texture: PixelArt.floorBackdrop(biome: biome, cols: cols, rows: rows))
    bg.size = CGSize(width: CGFloat(cols) * 32, height: CGFloat(rows) * 32)
    bg.zPosition = -20
    scene.addChild(bg)
    let shade = SKSpriteNode(color: UIColor(hex: 0x0d0b14, alpha: 0.74), size: bg.size)
    shade.zPosition = -19
    scene.addChild(shade)
    let vig = SKSpriteNode(texture: PixelArt.vignette, size: CGSize(width: scene.size.width * 1.1, height: scene.size.height * 1.25))
    vig.zPosition = -18
    scene.addChild(vig)
    // drifting motes (whole-pixel squares)
    let emit = SKAction.run { [weak scene] in
        guard let scene else { return }
        let m = SKSpriteNode(color: UIColor(hex: [0xc77dff, 0x7ef0ff, 0xf2c94c].randomElement()!, alpha: 0.7), size: CGSize(width: 2, height: 2))
        m.position = CGPoint(x: rnd(-scene.size.width / 2, scene.size.width / 2), y: -scene.size.height / 2 - 5)
        m.zPosition = -17
        m.run(.sequence([.group([.moveBy(x: rnd(-40, 40), y: scene.size.height + 10, duration: Double(rnd(6, 10))),
                                 .sequence([.wait(forDuration: 3.5), .fadeOut(withDuration: 2.5)])]), .removeFromParent()]))
        scene.addChild(m)
    }
    scene.run(.repeatForever(.sequence([emit, .wait(forDuration: 0.3)])))
}

func heroSprite(_ h: HeroDef, scale: CGFloat) -> SKSpriteNode {
    let s = pixelSprite(h.texture, scale: scale)
    s.anchorPoint = CGPoint(x: 0.5, y: 0)   // breathe from the feet
    s.run(.repeatForever(.sequence([.scaleY(to: 0.96, duration: 0.55), .scaleY(to: 1, duration: 0.55)])))
    return s
}

/// Gem counter in a pill (top-right of menus).
func gemCounter(_ scene: SKScene, value: Int, right: CGFloat, top: CGFloat) -> TextNode {
    let label = TextNode("\(value)", size: 14, color: UIStyle.gem, align: .left)
    let icon = pixelSprite(Tex.gem, scale: 1.25)
    let w = Layout.snap(label.width + icon.size.width + 30)
    let pill = PixelPanel(size: CGSize(width: w, height: 30), fill: 0x120e1c, border: 0x2a4a50, alpha: 0.85)
    pill.position = CGPoint(x: Layout.snap(right - w / 2), y: Layout.snap(top - 15))
    scene.addChild(pill)
    icon.position = CGPoint(x: Layout.snap(-w / 2 + 12 + icon.size.width / 2), y: 0)
    pill.addChild(icon)
    label.position = CGPoint(x: Layout.snap(icon.position.x + icon.size.width / 2 + 7), y: 0)
    pill.addChild(label)
    return label
}

/// Usable horizontal half-width inside the safe area.
func safeHalfWidth(_ size: CGSize) -> CGFloat {
    size.width / 2 - max(20, max(Layout.safe.left, Layout.safe.right) + 10)
}

// MARK: - Main menu

final class MenuScene: MenuBase {
    private var ranksButton: ButtonNode?

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        NotificationCenter.default.addObserver(self, selector: #selector(gameCenterChanged), name: GameCenter.changed, object: nil)
        gameCenterChanged()
    }

    override func willMove(from view: SKView) {
        super.willMove(from: view)
        NotificationCenter.default.removeObserver(self, name: GameCenter.changed, object: nil)
    }

    @objc private func gameCenterChanged() {
        ranksButton?.isHidden = !GameCenter.isSignedIn
        GameCenter.presentPendingSignIn()
    }

    override func build() {
        backdrop(self, biome: 3)
        let w = size.width, h = size.height
        let half = safeHalfWidth(size)
        let top = h / 2 - max(10, Layout.safe.top + 8)

        // Title with a one-pixel extrude
        let titleSize = min(48, w * 0.055)
        let titleNode = SKNode()
        let shadow = TextNode("RIFT DELVERS", size: titleSize, color: UIColor(hex: 0x4a2f78))
        let title = TextNode("RIFT DELVERS", size: titleSize, color: UIColor(hex: 0xece0ff))
        let step = Layout.pixel(max(1, titleSize / 7))
        shadow.position = CGPoint(x: 0, y: -step)
        titleNode.addChild(shadow)
        titleNode.addChild(title)
        titleNode.position = CGPoint(x: 0, y: Layout.snap(min(h * 0.29, top - 56)))
        titleNode.run(.repeatForever(.sequence([.moveBy(x: 0, y: 4, duration: 1.4), .moveBy(x: 0, y: -4, duration: 1.4)])))
        addChild(titleNode)
        let sub = TextNode("Delve the rift. Claim the loot. Survive.", size: 11, color: UIColor(hex: 0xb4a4d8))
        sub.position = CGPoint(x: 0, y: Layout.snap(titleNode.position.y - title.height / 2 - 16))
        addChild(sub)

        // Mode buttons with captions, spread over the space between the subtitle and the stats line
        let cornerW: CGFloat = 120, cornerH: CGFloat = 30
        let stats = fittedText("Runs \(Save.runs)  ·  Victories \(Save.victories)  ·  Genesis clears \(Save.genesisVictories)  ·  Foes slain \(Save.totalKills)",
                               size: 9, maxWidth: half * 2 - 2 * (cornerW + 12), color: UIStyle.textDim)
        let bottomY = Layout.snap(-h / 2 + max(10, Layout.safe.bottom + 4) + cornerH / 2)
        stats.position = CGPoint(x: 0, y: bottomY)
        addChild(stats)
        // bottom corners: the weapon codex and seed runs
        _ = button("CODEX", at: CGPoint(x: Layout.snap(-half + cornerW / 2), y: bottomY), size: CGSize(width: cornerW, height: cornerH),
                   color: 0x2e2840, fontSize: 11) { [weak self] in
            guard let self else { return }
            self.goTo(CodexScene(size: self.size))
        }
        _ = button("SEED RUN", at: CGPoint(x: Layout.snap(half - cornerW / 2), y: bottomY), size: CGSize(width: cornerW, height: cornerH),
                   color: 0x2e2840, fontSize: 11) { [weak self] in
            SystemUI.askSeed { seed in
                guard let self else { return }
                self.goTo(GameScene(size: self.size, state: Daily.seededRun(seed: seed, hero: Daily.hero(Int(seed)))))
            }
        }
        let bw: CGFloat = 256, bh: CGFloat = 44
        let spanTop = sub.position.y - sub.height / 2 - 8, spanBottom = bottomY + cornerH / 2 + 2
        let stepY = min(bh + 44, (spanTop - spanBottom) / 3)
        // each slot holds a button with its caption underneath, so the button sits a little above the slot's middle
        let advY = Layout.snap(spanTop - (spanTop - spanBottom - 3 * stepY) / 2 - stepY / 2 + 9)
        let adv = button("ADVENTURE", at: CGPoint(x: 0, y: advY), size: CGSize(width: bw, height: bh), color: 0x3d6bd6, fontSize: 20) { [weak self] in
            guard let self else { return }
            self.goTo(HeroSelectScene(size: self.size, mode: .adventure))
        }
        let advSub = TextNode("3 realms · 15 floors · blessings & bosses", size: 9, color: UIStyle.textMid)
        advSub.position = CGPoint(x: 0, y: Layout.snap(-bh / 2 - 12))
        adv.addChild(advSub)

        let gen = button("GENESIS MODE", at: CGPoint(x: 0, y: Layout.snap(advY - stepY)), size: CGSize(width: bw, height: bh), color: 0x7a3ab0, fontSize: 20) { [weak self] in
            guard let self else { return }
            self.goTo(HeroSelectScene(size: self.size, mode: .genesis))
        }
        let genSub = TextNode("Mentor training · trials · the true final boss", size: 9, color: UIStyle.textMid)
        genSub.position = CGPoint(x: 0, y: Layout.snap(-bh / 2 - 12))
        gen.addChild(genSub)

        // Daily run: today's shared dungeon and hero
        let day = Daily.today
        let dailyHero = Daily.hero(day)
        let daily = button("DAILY RUN", at: CGPoint(x: 0, y: Layout.snap(advY - 2 * stepY)), size: CGSize(width: bw, height: bh), color: 0xa8741a, fontSize: 20) { [weak self] in
            guard let self else { return }
            self.goTo(DailyScene(size: self.size))
        }
        // one ranked attempt a day, then practice on the same dungeon
        let status = Daily.rankedAttemptLeft ? "1 ranked attempt"
            : (Save.dailyDay == day ? "ranked \(Save.dailyBest)" : "practice")
        let streak = Daily.currentStreak > 0 ? " · streak \(Daily.currentStreak)" : ""
        let dailySub = TextNode("\(Daily.label(day)) · \(dailyHero.name) · \(DailyRule.forDay(day).title) · \(status)\(streak)",
                                size: 9, color: UIStyle.textMid)
        dailySub.position = CGPoint(x: 0, y: Layout.snap(-bh / 2 - 12))
        daily.addChild(dailySub)

        // Hero (left) and the rift's master (right), centred in the space beside the buttons and their captions
        let inner = max(bw, advSub.width, genSub.width, dailySub.width) / 2
        let sideX = Layout.snap((inner + half) / 2 + 6)
        let midY = gen.position.y
        let hero = HeroDef.get(Save.selectedHero)
        let hs = heroSprite(hero, scale: min(3.5, max(1, (half - inner - 16) / (hero.texture.size().width * K.px))))
        let feetY = Layout.snap(midY - hs.size.height / 2)
        hs.position = CGPoint(x: -sideX, y: feetY)
        addChild(hs)
        let hshadow = pixelSprite(PixelArt.shadow, scale: 3)
        hshadow.position = CGPoint(x: -sideX, y: feetY + 2)
        hshadow.zPosition = -1
        addChild(hshadow)
        let heroName = TextNode(hero.name, size: 12, color: UIStyle.textMid)
        heroName.position = CGPoint(x: -sideX, y: Layout.snap(feetY - 20))
        addChild(heroName)

        let bossTex = Enemies.bosses[min(3, Enemies.bosses.count - 1)].texture
        let bossScale = min(3.2, 120 / max(1, bossTex.size().height * K.px), (half - inner - 16) / max(1, bossTex.size().width * K.px))
        let boss = pixelSprite(bossTex, scale: max(1, bossScale))
        boss.position = CGPoint(x: sideX, y: Layout.snap(midY + 6))
        boss.alpha = 0.92
        boss.run(.repeatForever(.sequence([.moveBy(x: 0, y: 6, duration: 1.1), .moveBy(x: 0, y: -6, duration: 1.1)])))
        addChild(boss)
        let bglow = SKSpriteNode(texture: PixelArt.softGlow, size: CGSize(width: boss.size.width * 2, height: boss.size.height * 1.6))
        bglow.color = UIColor(hex: 0x8a3aff)
        bglow.colorBlendFactor = 1
        bglow.blendMode = .add
        bglow.alpha = 0.18
        bglow.position = boss.position
        bglow.zPosition = -2
        addChild(bglow)

        // Corners: sound and music toggles, Game Center leaderboards and gems
        var soundBtn: ButtonNode!
        soundBtn = button(Save.soundOn ? "SOUND ON" : "SOUND OFF", at: CGPoint(x: Layout.snap(-half + 56), y: Layout.snap(top - 16)),
                          size: CGSize(width: 112, height: 32), color: 0x2e2840, fontSize: 11) {
            Save.soundOn.toggle()
            soundBtn.label.text = Save.soundOn ? "SOUND ON" : "SOUND OFF"
        }
        var musicBtn: ButtonNode!
        musicBtn = button(Save.musicOn ? "MUSIC ON" : "MUSIC OFF", at: CGPoint(x: Layout.snap(-half + 56 + 120), y: Layout.snap(top - 16)),
                          size: CGSize(width: 112, height: 32), color: 0x2e2840, fontSize: 11) {
            Save.musicOn.toggle()
            Audio.shared.refreshMusic()
            musicBtn.label.text = Save.musicOn ? "MUSIC ON" : "MUSIC OFF"
        }
        let gems = gemCounter(self, value: Save.gems, right: half, top: top)
        let gemsLeft = (gems.parent as? PixelPanel).map { $0.position.x - $0.size.width / 2 } ?? half - 80
        let ranks = button("GAME CENTER", at: CGPoint(x: Layout.snap(gemsLeft - 8 - 70), y: Layout.snap(top - 16)),
                           size: CGSize(width: 140, height: 32), color: 0x2e2840, fontSize: 11) {
            GameCenter.showLeaderboards()
        }
        ranks.isHidden = !GameCenter.isSignedIn
        ranksButton = ranks
    }
}

// MARK: - Hero select

final class HeroSelectScene: MenuBase {
    let mode: GameMode
    private var selected: String = Save.selectedHero
    private var cards: [String: PixelPanel] = [:]
    private let detail = SKNode()
    private var startButton: ButtonNode!
    private var detailSize = CGSize(width: 400, height: 120)

    init(size: CGSize, mode: GameMode) {
        self.mode = mode
        super.init(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func build() {
        backdrop(self, biome: mode == .genesis ? 3 : 0)
        let h = size.height
        let half = safeHalfWidth(size)
        let top = h / 2 - max(10, Layout.safe.top + 8)
        let accent = mode == .genesis ? UIColor(hex: 0xd0a0ff) : UIColor(hex: 0x9fc8ff)

        let title = TextNode(mode == .genesis ? "GENESIS MODE" : "ADVENTURE", size: 22, color: accent)
        title.position = CGPoint(x: 0, y: Layout.snap(top - title.height / 2 - 2))
        addChild(title)
        let heat = Heat.selected
        let heatNote = heat > 0 ? "  Heat \(heat): " + Heat.modifiers.prefix(heat).joined(separator: ", ") + "." : ""
        let hint = TextNode((mode == .genesis
                             ? "Train with the Mentor each floor. 3 upgrades empower your skill. Clear trials for gems."
                             : "Fight through 3 realms. Choose a blessing at the start of every floor.") + heatNote,
                            size: 9, color: UIStyle.textMid, wrap: half * 2 - 220)
        hint.position = CGPoint(x: 0, y: Layout.snap(title.position.y - title.height / 2 - 6 - hint.height / 2))
        addChild(hint)
        let gemsLabel = gemCounter(self, value: Save.gems, right: half, top: top)
        gemsLabel.name = "gems"

        // Buttons along the bottom
        let btnH: CGFloat = 42
        let by = Layout.snap(-h / 2 + max(12, Layout.safe.bottom + 6) + btnH / 2)

        // Vertical budget: cards + detail panel, centred between the header and the buttons
        let headerBottom = hint.position.y - hint.height / 2 - 8
        let buttonsTop = by + btnH / 2 + 8
        let avail = headerBottom - buttonsTop
        let detailH = Layout.snap(min(136, max(100, avail * 0.48)))
        let cardH = Layout.snap(min(128, max(84, avail - detailH - 10)))
        let blockTop = Layout.snap(headerBottom - max(0, avail - cardH - 10 - detailH) / 2)

        // Hero cards
        let heroes = HeroDef.all
        let n = CGFloat(max(1, heroes.count))
        let gap: CGFloat = 8
        let cardW = Layout.snap(min(108, (half * 2 - gap * (n - 1)) / n))
        let cy = Layout.snap(blockTop - cardH / 2)
        let unlocked = Save.unlocked
        for (i, hero) in heroes.enumerated() {
            let x = Layout.snap((CGFloat(i) - (n - 1) / 2) * (cardW + gap))
            let card = PixelPanel(size: CGSize(width: cardW, height: cardH), fill: UIStyle.cardFill, border: UIStyle.cardBorder)
            card.position = CGPoint(x: x, y: cy)
            addChild(card)
            cards[hero.id] = card
            let open = unlocked.contains(hero.id)
            let tex = hero.texture
            let feet = Layout.snap(-cardH / 2 + 38)
            let fit = min((cardH / 2 - 12 - feet) / (tex.size().height * K.px), (cardW - 20) / (tex.size().width * K.px), 2.5)
            let s = pixelSprite(tex, scale: max(1, fit))
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            s.position = CGPoint(x: 0, y: feet)
            if !open { s.color = UIColor(hex: 0x0d0b14); s.colorBlendFactor = 0.78 }
            let sh = pixelSprite(PixelArt.shadow, scale: 1.5)
            sh.position = CGPoint(x: 0, y: feet + 1)
            card.addChild(sh)
            card.addChild(s)
            let nm = fittedText(hero.name, size: 10, maxWidth: cardW - 10, color: open ? UIStyle.textHi : UIStyle.textDim)
            nm.position = CGPoint(x: 0, y: Layout.snap(-cardH / 2 + (open ? 20 : 26)))
            card.addChild(nm)
            if !open {
                let lock = pixelSprite(PixelArt.lock)
                lock.position = CGPoint(x: Layout.snap(cardW / 2 - 13), y: Layout.snap(cardH / 2 - 14))
                card.addChild(lock)
                let cost = TextNode("\(hero.cost)", size: 9, color: UIStyle.gem, align: .left)
                let gi = pixelSprite(Tex.gem, scale: 0.75)
                let tw = gi.size.width + 4 + cost.width
                gi.position = CGPoint(x: Layout.snap(-tw / 2 + gi.size.width / 2), y: Layout.snap(-cardH / 2 + 12))
                cost.position = CGPoint(x: Layout.snap(gi.position.x + gi.size.width / 2 + 4), y: gi.position.y)
                card.addChild(gi)
                card.addChild(cost)
            }
            // invisible button over the card
            let b = button("", at: card.position, size: CGSize(width: cardW, height: cardH), color: 0x000000) { [weak self] in
                self?.select(hero.id)
            }
            b.alpha = 0.011
        }

        // Detail panel under the cards
        let dTop = cy - cardH / 2 - 10
        detailSize = CGSize(width: Layout.snap(min(700, half * 2)), height: detailH)
        detail.position = CGPoint(x: 0, y: Layout.snap(dTop))
        addChild(detail)

        let bx = Layout.snap(detailSize.width / 2 - 90)
        _ = button("BACK", at: CGPoint(x: -bx, y: by), size: CGSize(width: 150, height: btnH), color: 0x4a4458) { [weak self] in
            guard let self else { return }
            self.goTo(MenuScene(size: self.size))
        }
        startButton = button("START", at: CGPoint(x: bx, y: by), size: CGSize(width: 180, height: btnH), color: 0x3d8a4a, fontSize: 18) { [weak self] in
            self?.startOrUnlock()
        }
        if Save.heatMax > 0 { addHeatPicker(y: by, height: btnH) }
        select(selected)
    }

    /// Unlocked by winning: harder runs for a bigger score (see Heat).
    private func addHeatPicker(y: CGFloat, height: CGFloat) {
        let heat = Heat.selected
        let label = TextNode("HEAT \(heat)", size: 13, color: heat > 0 ? UIColor(hex: 0xff9a4a) : UIStyle.textHi)
        label.position = CGPoint(x: 0, y: Layout.snap(y + 7))
        addChild(label)
        let mult = TextNode(heat > 0 ? "score x\(String(format: "%.1f", Heat.multiplier(heat)))" : "normal", size: 8, color: UIStyle.textDim)
        mult.position = CGPoint(x: 0, y: Layout.snap(y - 10))
        addChild(mult)
        let step = { [weak self] (d: Int) in
            Save.heat = max(0, min(Save.heatMax, heat + d))
            self?.rebuild()
        }
        let gap = Layout.snap(max(label.width, mult.width) / 2 + 28)
        let less = button("-", at: CGPoint(x: -gap, y: y), size: CGSize(width: 36, height: height), color: 0x4a4458) { step(-1) }
        let more = button("+", at: CGPoint(x: gap, y: y), size: CGSize(width: 36, height: height), color: 0x8a3a2a) { step(1) }
        less.isEnabled = heat > 0
        more.isEnabled = heat < Save.heatMax
    }

    private func select(_ id: String) {
        selected = id
        let unlocked = Save.unlocked.contains(id)
        if unlocked { Save.selectedHero = id }
        for (hid, c) in cards { c.setStyle(fill: hid == id ? 0x2e2648 : UIStyle.cardFill, border: hid == id ? 0xf2c94c : UIStyle.cardBorder) }
        let hero = HeroDef.get(id)
        startButton.label.text = unlocked ? "START" : "UNLOCK \(hero.cost)"
        startButton.setColor(unlocked ? 0x3d8a4a : (Save.gems >= hero.cost ? 0x1f9a8a : 0x5a5466))

        detail.removeAllChildren()
        let pw = detailSize.width, ph = detailSize.height
        let bg = panel(CGSize(width: pw, height: ph), fill: UIStyle.panelFill, border: UIStyle.panelBorder)
        bg.position = CGPoint(x: 0, y: -ph / 2)
        detail.addChild(bg)
        let weaponBoxW: CGFloat = min(150, pw * 0.26)
        let left = Layout.snap(-pw / 2 + 16)
        let textW = pw - weaponBoxW - 48

        let name = fittedText("\(hero.name) - \(hero.title)", size: 14, maxWidth: textW, color: UIColor(hex: 0xf2c94c), align: .left)
        name.position = CGPoint(x: left, y: Layout.snap(-12 - name.height / 2))
        detail.addChild(name)

        // stat chips
        var x = left
        let statY = Layout.snap(name.position.y - name.height / 2 - 14)
        for (icon, text) in [(Tex.heart, "\(hero.hp)"), (Tex.shield, "\(hero.armor)"), (Tex.bolt, "\(hero.energy)")] {
            let ic = pixelSprite(icon)
            ic.position = CGPoint(x: Layout.snap(x + ic.size.width / 2), y: statY)
            detail.addChild(ic)
            let t = TextNode(text, size: 10, color: UIStyle.textHi, align: .left)
            t.position = CGPoint(x: Layout.snap(x + ic.size.width + 5), y: statY)
            detail.addChild(t)
            x += ic.size.width + 5 + t.width + 16
        }
        let crit = TextNode("CRIT \(hero.crit)%", size: 10, color: UIStyle.textHi, align: .left)
        crit.position = CGPoint(x: Layout.snap(x), y: statY)
        detail.addChild(crit)

        let skillHead = TextNode(hero.skillName, size: 10, color: UIColor(hex: 0x9fc8ff), align: .left)
        skillHead.position = CGPoint(x: left, y: Layout.snap(statY - 20))
        detail.addChild(skillHead)
        let skill = wrappedLabel(hero.skillDesc, size: 9, width: textW, color: UIStyle.textMid, align: .left)
        skill.position = CGPoint(x: left, y: Layout.snap(skillHead.position.y - skillHead.height / 2 - 5))
        detail.addChild(skill)

        // starting weapon box
        let w = Weapons.get(hero.startWeapon)
        let boxH = min(ph - 24, 88)
        let box = PixelPanel(size: CGSize(width: weaponBoxW, height: boxH), fill: 0x15111f, border: 0x2e2744, style: .inset)
        box.position = CGPoint(x: Layout.snap(pw / 2 - 12 - weaponBoxW / 2), y: Layout.snap(-12 - boxH / 2))
        detail.addChild(box)
        let cap = fittedText("STARTING WEAPON", size: 8, maxWidth: weaponBoxW - 8, color: UIStyle.textDim, minSize: 6)
        cap.position = CGPoint(x: 0, y: Layout.snap(boxH / 2 - 12))
        box.addChild(cap)
        let tw = w.texture.size()
        let wfit = min(2, (weaponBoxW - 24) / (tw.width * K.px), (boxH - 44) / (tw.height * K.px))
        let ws = pixelSprite(w.texture, scale: max(0.5, wfit))
        ws.position = CGPoint(x: 0, y: Layout.snap(4))
        box.addChild(ws)
        let wn = fittedText(w.name, size: 10, maxWidth: weaponBoxW - 12, color: w.rarityColor)
        wn.position = CGPoint(x: 0, y: Layout.snap(-boxH / 2 + 12))
        box.addChild(wn)
    }

    private func startOrUnlock() {
        let hero = HeroDef.get(selected)
        if Save.unlocked.contains(hero.id) {
            Save.selectedHero = hero.id
            let state = RunState(mode: mode, hero: hero)
            state.heat = Heat.selected
            goTo(GameScene(size: size, state: state))
        } else if Save.gems >= hero.cost {
            Save.recordPurchase("hero." + hero.id, price: hero.cost)
            var u = Save.unlocked
            u.insert(hero.id)
            Save.unlocked = u
            Achievement.check()
            Audio.shared.play(.chest)
            removeAllChildren()
            buttons.removeAll()
            cards.removeAll()
            build()
            select(hero.id)
        } else {
            Audio.shared.play(.error)
        }
    }
}

// MARK: - Results

final class ResultScene: MenuBase {
    let state: RunState
    let result: RunResult
    private var victory: Bool { result.victory }

    init(size: CGSize, state: RunState, result: RunResult) {
        self.state = state
        self.result = result
        super.init(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func build() {
        backdrop(self, biome: state.biome)
        let h = size.height
        let half = safeHalfWidth(size)
        let top = h / 2 - max(10, Layout.safe.top + 8)
        let titleColor = victory ? UIColor(hex: 0xf2c94c) : UIColor(hex: 0xff6a6a)
        let title = TextNode(victory ? (state.mode == .genesis ? "GENESIS COMPLETE" : "VICTORY!") : "RUN OVER", size: 30, color: titleColor)
        title.position = CGPoint(x: 0, y: Layout.snap(top - title.height / 2 - 4))
        addChild(title)

        let btnH: CGFloat = 44
        let by = Layout.snap(-h / 2 + max(12, Layout.safe.bottom + 6) + btnH / 2)

        let t = Int(state.playTime)
        var rows: [(String, String)] = [
            ("Hero", "\(state.hero.name)  ·  \(state.daily.map { "Daily \(Daily.label($0))" } ?? state.modeName)"),
            ("Reached", "\(state.floorName)  \(state.biomeName)"),
            ("Time", "\(t / 60)m \(String(format: "%02d", t % 60))s"),
            ("Foes slain", "\(state.kills)   Elites \(state.elites)   Bosses \(state.bossesKilled)"),
            ("Gold held", "\(state.gold)   Blessings \(state.buffs.count)"),
            ("Score", "\(result.score)" + (state.daily == nil ? "" : (state.ranked ? "   Ranked for \(Daily.label(state.daily!))" : "   Practice, not ranked"))),
        ]
        if state.daily != nil && state.ranked {
            rows.append(("Daily streak", Daily.currentStreak == 1 ? "1 day" : "\(Daily.currentStreak) days in a row"))
        }
        if !result.achievements.isEmpty {
            rows.append(("Achievement", result.achievements.map(\.title).joined(separator: ", ")))
        }
        if state.mode == .genesis {
            rows.append(("Trials", "\(state.trialsDone) cleared   Mentor lessons \(state.mentorBuys.reduce(0, +))"))
        }

        // panel: hero portrait on the left, stats on the right, gems along the bottom
        let pw = Layout.snap(min(620, half * 2))
        let pTop = title.position.y - title.height / 2 - 10
        let pBottom = by + btnH / 2 + 10
        let rowH: CGFloat = min(22, (pTop - pBottom - 56) / CGFloat(rows.count))
        let ph = Layout.snap(min(pTop - pBottom, CGFloat(rows.count) * rowH + 64))
        let pc = Layout.snap((pTop + pBottom) / 2)
        let bg = panel(CGSize(width: pw, height: ph), fill: UIStyle.panelFill, border: UIStyle.panelBorder)
        bg.position = CGPoint(x: 0, y: pc)
        addChild(bg)

        let portraitW: CGFloat = min(150, pw * 0.28)
        let px = Layout.snap(-pw / 2 + 12 + portraitW / 2)
        let well = PixelPanel(size: CGSize(width: portraitW, height: ph - 24), fill: 0x15111f, border: 0x2e2744, style: .inset)
        well.position = CGPoint(x: px, y: pc)
        addChild(well)
        let hs = heroSprite(state.hero, scale: min(3, (ph - 60) / (state.hero.texture.size().height * K.px)))
        hs.position = CGPoint(x: px, y: Layout.snap(pc - hs.size.height / 2 + 6))
        if !victory {
            hs.removeAllActions()
            hs.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            hs.zRotation = .pi / 2
            hs.alpha = 0.75
            hs.position = CGPoint(x: px, y: pc)
        }
        addChild(hs)

        let colL = Layout.snap(px + portraitW / 2 + 18)
        let keyW = rows.map { TextNode($0.0.uppercased(), size: 9).width }.max() ?? 80
        let colV = Layout.snap(colL + max(92, keyW + 14))
        let valueW = pw / 2 - (colV - 0) - 14
        var y = Layout.snap(pc + ph / 2 - 22)
        for (k, v) in rows {
            let kl = TextNode(k.uppercased(), size: 9, color: UIStyle.textDim, align: .left)
            kl.position = CGPoint(x: colL, y: y)
            addChild(kl)
            let vl = fittedText(v, size: 11, maxWidth: valueW, color: UIStyle.textHi, align: .left)
            vl.position = CGPoint(x: colV, y: y)
            addChild(vl)
            y -= rowH
        }
        let rule = uiRule(width: pw / 2 - 14 - colL, color: UIStyle.panelBorder)
        rule.anchorPoint = CGPoint(x: 0, y: 0.5)
        rule.position = CGPoint(x: colL, y: Layout.snap(y + rowH / 2 - 2))
        addChild(rule)
        let gemIcon = pixelSprite(Tex.gem, scale: 1.5)
        gemIcon.position = CGPoint(x: Layout.snap(colL + gemIcon.size.width / 2), y: Layout.snap(y - 8))
        addChild(gemIcon)
        let g = TextNode("+\(result.gems) gems   (total \(Save.gems))", size: 13, color: UIStyle.gem, align: .left)
        g.position = CGPoint(x: Layout.snap(colL + gemIcon.size.width + 8), y: gemIcon.position.y)
        addChild(g)

        let bw = Layout.snap(min(180, (half * 2 - 24) / 3)), bx = bw + 12
        _ = button("MAIN MENU", at: CGPoint(x: -bx, y: by), size: CGSize(width: bw, height: btnH), color: 0x4a4458) { [weak self] in
            guard let self else { return }
            self.goTo(MenuScene(size: self.size))
        }
        _ = button("SHARE", at: CGPoint(x: 0, y: by), size: CGSize(width: bw, height: btnH), color: 0x3d5fb8) { [weak self] in
            guard let self else { return }
            SystemUI.share(Daily.shareText(self.state, victory: self.victory, score: self.result.score))
        }
        _ = button("PLAY AGAIN", at: CGPoint(x: bx, y: by), size: CGSize(width: bw, height: btnH), color: 0x3d8a4a) { [weak self] in
            guard let self else { return }
            let s = self.state
            let next: RunState
            if s.daily != nil {
                // through the confirm screen: after 00:00 UTC "again" would be tomorrow's ranked attempt
                self.goTo(DailyScene(size: self.size))
                return
            } else if let seed = s.seed {
                next = Daily.seededRun(seed: seed, hero: s.hero)          // the same seed again
            } else {
                next = RunState(mode: s.mode, hero: s.hero)
                next.heat = Heat.selected
            }
            self.goTo(GameScene(size: self.size, state: next))
        }
    }
}
