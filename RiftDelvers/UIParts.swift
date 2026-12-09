import SpriteKit

// Small shared UI building blocks (pixel-perfect, palette-consistent).

enum UIStyle {
    static let ink: UInt32 = 0x0d0b14
    static let panelFill: UInt32 = 0x1c1729
    static let panelBorder: UInt32 = 0x3b3354
    static let cardFill: UInt32 = 0x241e36
    static let cardBorder: UInt32 = 0x4a4068
    static let textHi = UIColor(hex: 0xf4f0ff)
    static let textMid = UIColor(hex: 0xc4bcdc)
    static let textDim = UIColor(hex: 0x948aae)
    static let gold = UIColor(hex: 0xf5c542)
    static let gem = UIColor(hex: 0x3ee0d0)
    static let skill = UIColor(hex: 0x9fc8ff)
}

/// A pixel label whose size steps down (never below `minSize`) until it fits `maxWidth`.
func fittedText(_ text: String, size: CGFloat, maxWidth: CGFloat, color: UIColor = .white,
                align: SKLabelHorizontalAlignmentMode = .center, minSize: CGFloat = 8) -> TextNode {
    var s = size
    var t = TextNode(text, size: s, color: color, align: align)
    while t.width > maxWidth && s > minSize {
        s -= 1
        t = TextNode(text, size: s, color: color, align: align)
    }
    // too wide even at the readable minimum (e.g. a long name on a narrow card): only then go smaller
    s = size
    while t.width > maxWidth && s > minSize {
        s -= 1
        t = TextNode(text, size: s, color: color, align: align, readableMin: false)
    }
    return t
}

/// Text on a translucent pixel pill sized to it.
final class PillLabel: SKNode {
    let label: TextNode
    private var bg: PixelPanel
    private let padX: CGFloat
    private let fill: UInt32, border: UInt32, bgAlpha: CGFloat

    init(_ text: String, size: CGFloat, color: UIColor = .white, fill: UInt32 = 0x120e1c, border: UInt32 = 0x2e2744,
         alpha: CGFloat = 0.78, padX: CGFloat = 12) {
        label = TextNode(text, size: size, color: color)
        self.padX = padX
        self.fill = fill
        self.border = border
        bgAlpha = alpha
        bg = PixelPanel(size: CGSize(width: 24, height: 24), fill: fill, border: border, alpha: alpha)
        super.init()
        addChild(label)
        relayout()
    }

    required init?(coder: NSCoder) { fatalError() }

    var text: String {
        get { label.text }
        set { guard newValue != label.text else { return }; label.text = newValue; relayout() }
    }

    var height: CGFloat { bg.size.height }

    private func relayout() {
        bg.removeFromParent()
        let w = max(24, Layout.snap(label.width + padX * 2)), h = max(20, Layout.snap(label.height + 10))
        bg = PixelPanel(size: CGSize(width: w, height: h), fill: fill, border: border, alpha: bgAlpha)
        bg.zPosition = -1
        insertChild(bg, at: 0)
        isHidden = label.text.isEmpty
    }
}

/// 1px-art horizontal rule (e.g. inside panels).
func uiRule(width: CGFloat, color: UInt32, alpha: CGFloat = 1) -> SKSpriteNode {
    let n = SKSpriteNode(color: UIColor(hex: color, alpha: alpha), size: CGSize(width: Layout.snap(width), height: K.px))
    return n
}

extension PixelArt {
    /// Four-corner target reticle (does not need rotation to read).
    static var reticle: SKTexture {
        texture("ui_reticle", [
            "kkkk.....kkkk",
            "krrk.....krrk",
            "kr.........rk",
            "kk.........kk",
            ".............",
            ".............",
            ".............",
            ".............",
            ".............",
            "kk.........kk",
            "kr.........rk",
            "krrk.....krrk",
            "kkkk.....kkkk",
        ], ["k": 0x2a0a10, "r": 0xff5a5a])
    }

    /// Pause glyph for the round pause button.
    static var pauseGlyph: SKTexture {
        texture("ui_pause", ["kkk.kkk", "kwk.kwk", "kwk.kwk", "kwk.kwk", "kwk.kwk", "kwk.kwk", "kkk.kkk"],
                ["k": 0x0d0b14, "w": 0xf4f0ff])
    }

    /// Small padlock icon for locked heroes.
    static var lock: SKTexture {
        texture("ui_lock", [
            "..kkk..",
            ".kk.kk.",
            ".k...k.",
            "kkkkkkk",
            "khhhhak",
            "khakhak",
            "kaaaaak",
            "kkkkkkk",
        ], ["k": 0x0d0b14, "h": 0xd8d0e8, "a": 0x8a82a0])
    }
}
