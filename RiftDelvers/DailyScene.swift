import SpriteKit

/// The daily run's start screen: today's hero, realms and rule, the one ranked attempt (so a stray tap
/// can't burn it), the streak, and when the next daily starts.
final class DailyScene: MenuBase {
    private let day = Daily.today

    override func build() {
        backdrop(self, biome: 3)
        let h = size.height
        let half = safeHalfWidth(size)
        let top = h / 2 - max(10, Layout.safe.top + 8)
        let rule = DailyRule.forDay(day)
        let hero = Daily.hero(day)

        let title = TextNode("DAILY RUN · \(Daily.label(day))", size: 26, color: UIColor(hex: 0xf2c94c))
        title.position = CGPoint(x: 0, y: Layout.snap(top - title.height / 2 - 4))
        addChild(title)
        _ = gemCounter(self, value: Save.gems, right: half, top: top)

        let ranked: String
        if Daily.rankedAttemptLeft {
            ranked = "1 attempt left. It counts the moment it starts."
        } else if Save.dailyDay == day {
            ranked = "Used: scored \(Save.dailyBest). Practice runs don't count."
        } else {
            ranked = "Used. Practice runs don't count."
        }
        let streak = Daily.currentStreak
        let realms = Daily.seededRun(seed: UInt64(day), hero: hero).biomePlan.prefix(3).map(Biome.name).joined(separator: " > ")
        let rows: [(String, String, UInt32)] = [
            ("Hero", "\(hero.name) - \(hero.title)", 0xece0ff),
            ("Realms", realms, 0xece0ff),
            ("Today's rule", "\(rule.title): \(rule.desc)", 0xffb04a),
            ("Ranked", ranked, Daily.rankedAttemptLeft ? 0x7ef0c0 : 0xb4a4d8),
            ("Streak", streak > 0 ? "\(streak) day\(streak == 1 ? "" : "s") in a row" : "Finish a ranked daily to start one", 0xece0ff),
            ("Next daily", "", 0xb4a4d8),
        ]

        let btnH: CGFloat = 44
        let by = Layout.snap(-h / 2 + max(12, Layout.safe.bottom + 6) + btnH / 2)
        let pw = Layout.snap(min(640, half * 2))
        let pTop = title.position.y - title.height / 2 - 14, pBottom = by + btnH / 2 + 14
        let rowH: CGFloat = min(30, (pTop - pBottom - 24) / CGFloat(rows.count))
        let ph = Layout.snap(CGFloat(rows.count) * rowH + 24)
        let pc = Layout.snap((pTop + pBottom) / 2)
        let bg = panel(CGSize(width: pw, height: ph), fill: UIStyle.panelFill, border: UIStyle.panelBorder)
        bg.position = CGPoint(x: 0, y: pc)
        addChild(bg)

        let portraitW: CGFloat = min(130, pw * 0.24)
        let px = Layout.snap(-pw / 2 + 12 + portraitW / 2)
        let well = PixelPanel(size: CGSize(width: portraitW, height: ph - 24), fill: 0x15111f, border: 0x2e2744, style: .inset)
        well.position = CGPoint(x: px, y: pc)
        addChild(well)
        let hs = heroSprite(hero, scale: min(3, (ph - 60) / (hero.texture.size().height * K.px), (portraitW - 20) / (hero.texture.size().width * K.px)))
        hs.position = CGPoint(x: px, y: Layout.snap(pc - hs.size.height / 2))
        addChild(hs)

        let colL = Layout.snap(px + portraitW / 2 + 16)
        let keyW = rows.map { TextNode($0.0.uppercased(), size: 9).width }.max() ?? 90
        let colV = Layout.snap(colL + keyW + 14)
        let valueW = pw / 2 - colV - 14
        var y = Layout.snap(pc + ph / 2 - 12 - rowH / 2)
        var countdown: TextNode?
        for (k, v, c) in rows {
            let kl = TextNode(k.uppercased(), size: 9, color: UIStyle.textDim, align: .left)
            kl.position = CGPoint(x: colL, y: y)
            addChild(kl)
            let vl = fittedText(v.isEmpty ? Daily.nextDailyText() : v, size: 11, maxWidth: valueW, color: UIColor(hex: c), align: .left)
            vl.position = CGPoint(x: colV, y: y)
            addChild(vl)
            if v.isEmpty { countdown = vl }
            y -= rowH
        }
        if let countdown {
            countdown.run(.repeatForever(.sequence([.wait(forDuration: 5), .run { countdown.text = Daily.nextDailyText() }])))
        }

        let canRank = Daily.rankedAttemptLeft
        let bw = Layout.snap(min(190, (half * 2 - 24) / 3)), bx = bw + 12
        _ = button("BACK", at: CGPoint(x: -bx, y: by), size: CGSize(width: bw, height: btnH), color: 0x4a4458) { [weak self] in
            guard let self else { return }
            self.goTo(MenuScene(size: self.size))
        }
        _ = button("PRACTICE", at: CGPoint(x: canRank ? 0 : bx, y: by), size: CGSize(width: bw, height: btnH), color: 0x3d5fb8) { [weak self] in
            self?.start(ranked: false)
        }
        if canRank {
            _ = button("RANKED RUN", at: CGPoint(x: bx, y: by), size: CGSize(width: bw, height: btnH), color: 0xa8741a) { [weak self] in
                self?.start(ranked: true)
            }
        }
    }

    private func start(ranked: Bool) {
        // the day may have rolled over while this screen was open
        guard Daily.today == day else { rebuild(); return }
        goTo(GameScene(size: size, state: Daily.newRun(day: day, ranked: ranked)))
    }
}
