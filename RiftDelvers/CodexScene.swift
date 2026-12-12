import SpriteKit

/// The weapon codex: every weapon, shown once the player has held it. Sealed weapons (Legendary and
/// Mythic) never drop on normal runs until they are unsealed with gems.
final class CodexScene: MenuBase {
    private var page: Int

    init(size: CGSize, page: Int = 0) {
        self.page = page
        super.init(size: size)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func build() {
        let h = size.height
        let half = size.width / 2 - max(20, max(Layout.safe.left, Layout.safe.right) + 10)
        let top = h / 2 - max(10, Layout.safe.top + 8)
        let found = Save.discovered

        let title = TextNode("WEAPON CODEX", size: 22, color: UIColor(hex: 0xf2c94c))
        title.position = CGPoint(x: 0, y: Layout.snap(top - title.height / 2 - 2))
        addChild(title)
        let hint = TextNode("Discovered \(found.count)/\(Weapons.all.count). Sealed weapons never drop until you unseal them with gems.",
                            size: 9, color: UIStyle.textMid, wrap: half * 2 - 220)
        hint.position = CGPoint(x: 0, y: Layout.snap(title.position.y - title.height / 2 - 6 - hint.height / 2))
        addChild(hint)
        _ = gemCounter(self, value: Save.gems, right: half, top: top)

        // bottom row: back, paging
        let btnH: CGFloat = 40
        let by = Layout.snap(-h / 2 + max(12, Layout.safe.bottom + 6) + btnH / 2)

        // grid between the header and the buttons
        let gap: CGFloat = 8
        let gridTop = hint.position.y - hint.height / 2 - 10, gridBottom = by + btnH / 2 + 10
        let cols = max(4, min(9, Int((half * 2 + gap) / (100 + gap))))
        let rows = max(2, min(4, Int((gridTop - gridBottom + gap) / (78 + gap))))
        let cellW = Layout.snap((half * 2 - gap * CGFloat(cols - 1)) / CGFloat(cols))
        let cellH = Layout.snap(min(96, (gridTop - gridBottom - gap * CGFloat(rows - 1)) / CGFloat(rows)))
        let perPage = cols * rows
        let pages = (Weapons.all.count + perPage - 1) / perPage
        page = min(page, pages - 1)
        let blockH = CGFloat(rows) * cellH + CGFloat(rows - 1) * gap
        let y0 = Layout.snap((gridTop + gridBottom) / 2 + blockH / 2 - cellH / 2)

        for (i, w) in Weapons.all.dropFirst(page * perPage).prefix(perPage).enumerated() {
            let c = i % cols, r = i / cols
            let p = CGPoint(x: Layout.snap((CGFloat(c) - CGFloat(cols - 1) / 2) * (cellW + gap)), y: Layout.snap(y0 - CGFloat(r) * (cellH + gap)))
            cell(w, at: p, size: CGSize(width: cellW, height: cellH), known: found.contains(w.id))
        }

        _ = button("BACK", at: CGPoint(x: Layout.snap(-half + 75), y: by), size: CGSize(width: 150, height: btnH), color: 0x4a4458) { [weak self] in
            guard let self else { return }
            self.goTo(MenuScene(size: self.size))
        }
        let pageLabel = TextNode("\(page + 1) / \(pages)", size: 12, color: UIStyle.textMid)
        pageLabel.position = CGPoint(x: Layout.snap(half - 150), y: by)
        addChild(pageLabel)
        let prev = button("<", at: CGPoint(x: Layout.snap(half - 215), y: by), size: CGSize(width: 54, height: btnH), color: 0x3d5fb8) { [weak self] in
            self?.turn(-1)
        }
        let next = button(">", at: CGPoint(x: Layout.snap(half - 85), y: by), size: CGSize(width: 54, height: btnH), color: 0x3d5fb8) { [weak self] in
            self?.turn(1)
        }
        prev.isEnabled = page > 0
        next.isEnabled = page < pages - 1
    }

    private func turn(_ d: Int) {
        page += d
        rebuild()
    }

    private func cell(_ w: WeaponDef, at p: CGPoint, size: CGSize, known: Bool) {
        let sealed = Codex.isSealed(w)
        let node: SKNode
        if sealed {
            // sealed cells are buttons: tap to unseal
            let b = button("", at: p, size: size, color: UIStyle.cardFill, style: .panel) { [weak self] in self?.unseal(w) }
            b.setFrame(fill: 0x1a1526, border: Save.gems >= Codex.price(w) ? 0x1f9a8a : UIStyle.cardBorder)
            node = b
        } else {
            let panel = PixelPanel(size: size, fill: UIStyle.cardFill, border: known ? darken(K.rarityColors[w.rarity], 0.35) : UIStyle.cardBorder)
            panel.position = p
            addChild(panel)
            node = panel
        }

        let tex = w.texture
        let fit = min(2, (size.width - 18) / (tex.size().width * K.px), (size.height - 34) / (tex.size().height * K.px))
        let icon = pixelSprite(tex, scale: max(0.5, fit))
        icon.position = CGPoint(x: 0, y: Layout.snap(9))
        if !known {   // a silhouette until held once
            icon.color = UIColor(hex: 0x0d0b14)
            icon.colorBlendFactor = 1
            icon.alpha = 0.75
        }
        node.addChild(icon)

        let caption: TextNode
        if sealed {
            caption = TextNode("\(Codex.price(w))", size: 9, color: UIStyle.gem)
            let gem = pixelSprite(Tex.gem, scale: 0.75)
            let tw = gem.size.width + 4 + caption.width
            gem.position = CGPoint(x: Layout.snap(-tw / 2 + gem.size.width / 2), y: Layout.snap(-size.height / 2 + 14))
            caption.position = CGPoint(x: Layout.snap(gem.position.x + gem.size.width / 2 + 4 + caption.width / 2), y: gem.position.y)
            node.addChild(gem)
            let lock = pixelSprite(PixelArt.lock)
            lock.position = CGPoint(x: Layout.snap(size.width / 2 - 11), y: Layout.snap(size.height / 2 - 11))
            node.addChild(lock)
        } else {
            caption = fittedText(known ? w.name : "???", size: 8, maxWidth: size.width - 8,
                                 color: known ? UIColor(hex: K.rarityColors[w.rarity]) : UIStyle.textDim, minSize: 6)
            caption.position = CGPoint(x: 0, y: Layout.snap(-size.height / 2 + 14))
        }
        node.addChild(caption)
    }

    private func unseal(_ w: WeaponDef) {
        if Codex.unseal(w) {
            Audio.shared.play(.chest)
            rebuild()
        } else {
            Audio.shared.play(.error)
        }
    }
}
