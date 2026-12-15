import SpriteKit

/// Modal layer shown inside the HUD; gameplay is frozen while one is visible.
class Overlay: SKNode {
    var buttons: [ButtonNode] = []
    private(set) var size: CGSize
    private let dim = SKSpriteNode(color: UIColor(hex: 0x07060b, alpha: 0.72), size: .zero)

    init(size: CGSize) {
        self.size = size
        super.init()
        dim.size = CGSize(width: size.width + 40, height: size.height + 40)
        dim.zPosition = -1
        addChild(dim)
    }

    required init?(coder: NSCoder) { fatalError() }

    func layout(_ s: CGSize) {
        size = s
        dim.size = CGSize(width: s.width + 40, height: s.height + 40)
    }

    func tap(_ p: CGPoint) {
        for b in buttons where b.isEnabled && b.hit(p) {
            b.activate()
            return
        }
    }

    @discardableResult
    func addButton(_ title: String, at p: CGPoint, size: CGSize, color: UInt32, fontSize: CGFloat = 16,
                   style: PixelPanel.Style = .button, onTap: @escaping () -> Void) -> ButtonNode {
        let b = ButtonNode(title, size: size, color: color, fontSize: fontSize, style: style, onTap: onTap)
        b.position = p
        addChild(b)
        buttons.append(b)
        return b
    }

    /// Usable width inside the safe area with a margin on both sides.
    var safeWidth: CGFloat {
        size.width - 2 * max(24, max(Layout.safe.left, Layout.safe.right) + 12)
    }
}

func wrappedLabel(_ text: String, size: CGFloat, width: CGFloat, color: UIColor = UIColor(white: 0.9, alpha: 1),
                  align: SKLabelHorizontalAlignmentMode = .center) -> TextNode {
    TextNode(text, size: size, color: color, align: align, wrap: width, top: true)
}

final class BuffChoiceOverlay: Overlay {
    init(size: CGSize, choices: [BuffDef], owned: [BuffID] = [], onPick: @escaping (BuffDef) -> Void) {
        super.init(size: size)
        let n = CGFloat(max(1, choices.count))
        let gapX: CGFloat = 16
        let cardW = Layout.snap(min(196, (safeWidth - gapX * (n - 1)) / n))
        // tall enough that the longest description clears the "Tap to choose" line
        let descH = choices.map { wrappedLabel($0.desc, size: 10, width: cardW - 24).height }.max() ?? 0
        let cardH: CGFloat = min(max(184, Layout.snap(140 + descH)), Layout.snap(size.height - 150))

        let title = TextNode("Choose a Blessing", size: 22, color: UIColor(hex: 0xf2c94c))
        let hint = Buffs.comboHint(owned).map { "Next combo: \($0)." } ?? "Two blessings from each of two schools open their combo."
        let sub = fittedText(hint, size: 10, maxWidth: safeWidth, color: UIStyle.textMid)
        // vertically centre title + cards as one block
        let block = title.height + 8 + sub.height + 18 + cardH
        let top = Layout.snap(block / 2 + 8)
        title.position = CGPoint(x: 0, y: Layout.snap(top - title.height / 2))
        addChild(title)
        sub.position = CGPoint(x: 0, y: Layout.snap(title.position.y - title.height / 2 - 8 - sub.height / 2))
        addChild(sub)
        let cardY = Layout.snap(sub.position.y - sub.height / 2 - 18 - cardH / 2)

        for (i, b) in choices.enumerated() {
            let x = Layout.snap((CGFloat(i) - (n - 1) / 2) * (cardW + gapX))
            let card = addButton("", at: CGPoint(x: x, y: cardY), size: CGSize(width: cardW, height: cardH),
                                 color: UIStyle.cardFill, style: .panel) { onPick(b) }
            card.setFrame(fill: UIStyle.cardFill, border: darken(b.color, 0.25))
            // colour band across the top of the card
            let band = SKSpriteNode(color: UIColor(hex: darken(b.color, 0.45)), size: CGSize(width: cardW - 8, height: 40))
            band.position = CGPoint(x: 0, y: cardH / 2 - 4 - 20)
            card.addChild(band)
            let bandLine = SKSpriteNode(color: UIColor(hex: b.color), size: CGSize(width: cardW - 8, height: 2))
            bandLine.position = CGPoint(x: 0, y: cardH / 2 - 4 - 41)
            card.addChild(bandLine)
            let gem = pixelSprite(Tex.gem(b.color), scale: 1.5)
            gem.position = CGPoint(x: 0, y: Layout.snap(cardH / 2 - 24))
            gem.run(.repeatForever(.sequence([.moveBy(x: 0, y: 2, duration: 0.6), .moveBy(x: 0, y: -2, duration: 0.6)])))
            card.addChild(gem)
            let name = fittedText(b.name, size: 14, maxWidth: cardW - 20, color: UIColor(hex: lighten(b.color, 0.25)))
            name.position = CGPoint(x: 0, y: Layout.snap(cardH / 2 - 64))
            card.addChild(name)
            let opens = Buffs.opens(b, owned: owned)
            let tag = fittedText((opens.map { "\(b.school.name) · opens \($0.name)" } ?? b.tag).uppercased(), size: 8, maxWidth: cardW - 16,
                                 color: UIColor(hex: b.isCombo || opens != nil ? 0xf2c94c : b.school.color), minSize: 6)
            tag.position = CGPoint(x: 0, y: Layout.snap(name.position.y - name.height / 2 - 4 - tag.height / 2))
            card.addChild(tag)
            let desc = wrappedLabel(b.desc, size: 10, width: cardW - 24, color: UIStyle.textMid)
            desc.position = CGPoint(x: 0, y: Layout.snap(tag.position.y - tag.height / 2 - 8))
            card.addChild(desc)
            let hint = fittedText(Gamepad.shared.isConnected ? "Press A" : Gamepad.shared.prefersKeyboard ? "Press Space" : "Tap to choose", size: 8, maxWidth: cardW - 16,
                                  color: UIStyle.textDim, minSize: 6)
            hint.position = CGPoint(x: 0, y: Layout.snap(-cardH / 2 + 14))
            card.addChild(hint)
            card.alpha = 0
            card.setScale(0.9)
            card.run(.sequence([.wait(forDuration: 0.06 * Double(i)), .group([.fadeIn(withDuration: 0.18), .scale(to: 1, duration: 0.18)])]))
        }
    }

    required init?(coder: NSCoder) { fatalError() }
}

final class PauseOverlay: Overlay {
    private var soundButton: ButtonNode!
    private var musicButton: ButtonNode!

    init(size: CGSize, state: RunState, onResume: @escaping () -> Void, onQuit: @escaping () -> Void) {
        super.init(size: size)
        let pw = Layout.snap(min(600, safeWidth))
        let inner = pw - 40
        let left = -pw / 2 + 20

        let title = TextNode("PAUSED", size: 24, color: UIStyle.textHi)
        let info = fittedText("\(state.hero.name)  ·  \(state.modeName)  ·  Floor \(state.floorName)  ·  Kills \(state.kills)",
                              size: 10, maxWidth: inner, color: UIStyle.textMid)
        let skillHead = TextNode("SKILL \(state.skillLevel > 1 ? "II" : "I") - \(state.hero.skillName)", size: 10,
                                 color: UIColor(hex: 0x9fc8ff), align: .left)
        let skill = wrappedLabel(state.skillLevel > 1 ? state.hero.skillUpgrade : state.hero.skillDesc, size: 9, width: inner,
                                 color: UIStyle.textMid, align: .left)
        let names = state.buffs.map { Buffs.get($0).name }
        let buffHead = TextNode("BLESSINGS", size: 10, color: UIColor(hex: 0xf2c94c), align: .left)
        let buffs = wrappedLabel(names.isEmpty ? "None yet" : names.joined(separator: ", "), size: 9, width: inner,
                                 color: UIStyle.textMid, align: .left)
        let weapHead = TextNode("WEAPONS", size: 10, color: UIColor(hex: 0xd8b08a), align: .left)
        let weapons = wrappedLabel(state.weapons.map { $0.name }.joined(separator: "  /  "), size: 9, width: inner,
                                   color: UIStyle.textMid, align: .left)

        let btnH: CGFloat = 40
        let sections: [(TextNode, TextNode)] = [(skillHead, skill), (buffHead, buffs), (weapHead, weapons)]
        var contentH = title.height + 8 + info.height + 14
        for (h, b) in sections { contentH += h.height + 4 + b.height + 10 }
        contentH += 6 + btnH
        let maxH = size.height - 24
        let ph = Layout.snap(min(maxH, contentH + 36))
        let bg = panel(CGSize(width: pw, height: ph), fill: UIStyle.panelFill, border: UIStyle.panelBorder, alpha: 0.97)
        addChild(bg)

        var y = ph / 2 - 18
        func place(_ n: TextNode, x: CGFloat, topAligned: Bool, gap: CGFloat) {
            n.position = CGPoint(x: x, y: Layout.snap(topAligned ? y : y - n.height / 2))
            y -= n.height + gap
            addChild(n)
        }
        place(title, x: 0, topAligned: false, gap: 8)
        place(info, x: 0, topAligned: false, gap: 8)
        let rule = uiRule(width: inner, color: UIStyle.panelBorder)
        rule.position = CGPoint(x: 0, y: Layout.snap(y))
        addChild(rule)
        y -= 8
        for (h, b) in sections {
            place(h, x: left, topAligned: false, gap: 4)
            place(b, x: left, topAligned: true, gap: 10)
        }

        let by = Layout.snap(-ph / 2 + 16 + btnH / 2)
        let bw = Layout.snap(min(130, (inner - 36) / 4))
        func bx(_ i: CGFloat) -> CGFloat { Layout.snap((i - 1.5) * (bw + 12)) }
        addButton("RESUME", at: CGPoint(x: bx(0), y: by), size: CGSize(width: bw, height: btnH), color: 0x3d8a4a, onTap: onResume)
        soundButton = addButton(Save.soundOn ? "SOUND ON" : "SOUND OFF", at: CGPoint(x: bx(1), y: by), size: CGSize(width: bw, height: btnH),
                                color: 0x3d5fb8) { [weak self] in
            Save.soundOn.toggle()
            self?.soundButton.label.text = Save.soundOn ? "SOUND ON" : "SOUND OFF"
        }
        musicButton = addButton(Save.musicOn ? "MUSIC ON" : "MUSIC OFF", at: CGPoint(x: bx(2), y: by), size: CGSize(width: bw, height: btnH),
                                color: 0x3d5fb8) { [weak self] in
            Save.musicOn.toggle()
            Audio.shared.refreshMusic()
            self?.musicButton.label.text = Save.musicOn ? "MUSIC ON" : "MUSIC OFF"
        }
        addButton("QUIT RUN", at: CGPoint(x: bx(3), y: by), size: CGSize(width: bw, height: btnH), color: 0xa83a3a, onTap: onQuit)
    }

    required init?(coder: NSCoder) { fatalError() }
}

/// Yes / no question for actions that cannot be undone (e.g. quitting a run).
final class ConfirmOverlay: Overlay {
    init(size: CGSize, title: String, message: String, cancel: String, confirm: String,
         onCancel: @escaping () -> Void, onConfirm: @escaping () -> Void) {
        super.init(size: size)
        let pw = Layout.snap(min(460, safeWidth))
        let inner = pw - 40
        let head = TextNode(title, size: 22, color: UIStyle.textHi)
        let body = wrappedLabel(message, size: 12, width: inner, color: UIStyle.textMid)
        let btnH: CGFloat = 44
        let ph = Layout.snap(min(size.height - 24, 22 + head.height + 14 + body.height + 22 + btnH + 18))
        addChild(panel(CGSize(width: pw, height: ph), fill: UIStyle.panelFill, border: UIStyle.panelBorder, alpha: 0.97))

        head.position = CGPoint(x: 0, y: Layout.snap(ph / 2 - 22 - head.height / 2))
        addChild(head)
        body.position = CGPoint(x: 0, y: Layout.snap(head.position.y - head.height / 2 - 14))
        addChild(body)

        // the safe choice on the left, the destructive one well apart on the right
        let bw = Layout.snap(min(170, (inner - 40) / 2))
        let by = Layout.snap(-ph / 2 + 18 + btnH / 2)
        addButton(cancel, at: CGPoint(x: -(bw / 2 + 20), y: by), size: CGSize(width: bw, height: btnH), color: 0x3d8a4a, onTap: onCancel)
        addButton(confirm, at: CGPoint(x: bw / 2 + 20, y: by), size: CGSize(width: bw, height: btnH), color: 0xa83a3a, onTap: onConfirm)
    }

    required init?(coder: NSCoder) { fatalError() }
}
