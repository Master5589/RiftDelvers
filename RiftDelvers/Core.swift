import SpriteKit
import UIKit

// MARK: - Constants

enum K {
    static let tile: CGFloat = 32
    static let px: CGFloat = 2
    /// 1.0 keeps one art pixel (K.px = 2pt) at a whole number of device pixels on 2x and 3x screens.
    static let camScale: CGFloat = 1.0
    static let font = "AvenirNext-Heavy"
    static let mono = "Menlo-Bold"
    static let rarityColors: [UInt32] = [0xf2f2f2, 0x6ee06e, 0x5aa8ff, 0xc77dff, 0xffa53a, 0xff4d5e]
    static let rarityNames = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
}

enum Layout {
    static var safe: UIEdgeInsets = .zero
    /// Device pixels per point of the screen the game is shown on (set from the SKView).
    static var scale: CGFloat = 3

    static func adopt(_ view: UIView) {
        let s = view.traitCollection.displayScale
        if s >= 1 { scale = s }
    }

    /// Rounds a length / coordinate to whole device pixels.
    static func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
    static func snap(_ p: CGPoint) -> CGPoint { CGPoint(x: snap(p.x), y: snap(p.y)) }
    /// Points per art pixel for a desired size, rounded to a whole number (>= 1) of device pixels.
    static func pixel(_ v: CGFloat) -> CGFloat { max(1, (v * scale).rounded()) / scale }
    /// Smallest text pixel: at least 1.6pt, rounded up to whole device pixels, so no label is too small to read.
    static var minTextPixel: CGFloat { (1.6 * scale).rounded(.up) / scale }
}

// MARK: - Math

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
    static func += (a: inout CGPoint, b: CGPoint) { a = a + b }
    var length: CGFloat { (x * x + y * y).squareRoot() }
    var normalized: CGPoint { let l = length; return l > 0.0001 ? CGPoint(x: x / l, y: y / l) : .zero }
    var angle: CGFloat { atan2(y, x) }
    func dist(_ o: CGPoint) -> CGFloat { (self - o).length }
    static func polar(_ a: CGFloat, _ r: CGFloat = 1) -> CGPoint { CGPoint(x: cos(a) * r, y: sin(a) * r) }
}

func angleDiff(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
    var d = a - b
    while d > .pi { d -= 2 * .pi }
    while d < -.pi { d += 2 * .pi }
    return abs(d)
}

func rnd(_ a: CGFloat, _ b: CGFloat) -> CGFloat { CGFloat.random(in: a...b) }
func chance(_ p: Double) -> Bool { Double.random(in: 0..<1) < p }

struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

func tileHash(_ x: Int, _ y: Int, _ salt: Int = 0) -> UInt32 {
    var h = UInt32(truncatingIfNeeded: x &* 73_856_093 ^ y &* 19_349_663 ^ salt &* 83_492_791)
    h ^= h >> 13
    h = h &* 0x5BD1_E995
    h ^= h >> 15
    return h
}

// MARK: - Persistence

enum Save {
    private static let d = UserDefaults.standard
    static var gems: Int { get { d.integer(forKey: "gems") } set { d.set(newValue, forKey: "gems") } }
    static var unlocked: Set<String> {
        get { Set(d.stringArray(forKey: "unlocked") ?? ["warden", "ranger"]) }
        set { d.set(Array(newValue), forKey: "unlocked") }
    }
    static var selectedHero: String { get { d.string(forKey: "hero") ?? "warden" } set { d.set(newValue, forKey: "hero") } }
    static var soundOn: Bool { get { d.object(forKey: "sound") as? Bool ?? true } set { d.set(newValue, forKey: "sound") } }
    static var runs: Int { get { d.integer(forKey: "runs") } set { d.set(newValue, forKey: "runs") } }
    static var victories: Int { get { d.integer(forKey: "wins") } set { d.set(newValue, forKey: "wins") } }
    static var genesisVictories: Int { get { d.integer(forKey: "gwins") } set { d.set(newValue, forKey: "gwins") } }
    static var totalKills: Int { get { d.integer(forKey: "kills") } set { d.set(newValue, forKey: "kills") } }
    static var bestDepth: Int { get { d.integer(forKey: "best") } set { d.set(newValue, forKey: "best") } }
    static var tutorialDone: Bool { get { d.bool(forKey: "tutorial") } set { d.set(newValue, forKey: "tutorial") } }
    static var musicOn: Bool { get { d.object(forKey: "music") as? Bool ?? true } set { d.set(newValue, forKey: "music") } }
    /// Best daily-run score, and the day (yyyymmdd) it was set on.
    static var dailyDay: Int { get { d.integer(forKey: "dailyDay") } set { d.set(newValue, forKey: "dailyDay") } }
    static var dailyBest: Int { get { d.integer(forKey: "dailyBest") } set { d.set(newValue, forKey: "dailyBest") } }
}

enum Haptics {
    static let light = UIImpactFeedbackGenerator(style: .light)
    static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    static func hit() { light.impactOccurred() }
    static func big() { heavy.impactOccurred() }
}

// MARK: - UI helpers

/// Pixel-font label (see PixelFont). Keeps a label-like API.
final class TextNode: SKNode {
    private let sprite = SKSpriteNode()
    private var string: String
    private var col: UIColor
    private let pxScale: CGFloat
    private let align: SKLabelHorizontalAlignmentMode
    private let wrapPx: Int?

    var text: String {
        get { string }
        set { guard newValue != string else { return }; string = newValue; redraw() }
    }
    var color: UIColor {
        get { col }
        set { guard newValue != col else { return }; col = newValue; redraw() }
    }
    var width: CGFloat { sprite.size.width }
    var height: CGFloat { sprite.size.height }

    /// `readableMin: false` lets the text go below Layout.minTextPixel (only for text that cannot fit otherwise).
    init(_ string: String, size: CGFloat, color: UIColor = .white, font: String = K.font,
         align: SKLabelHorizontalAlignmentMode = .center, wrap: CGFloat? = nil, top: Bool = false, readableMin: Bool = true) {
        self.string = string
        col = color
        let ps = max(Layout.pixel(max(1, size / 7)), readableMin ? Layout.minTextPixel : 0)
        pxScale = ps
        self.align = align
        wrapPx = wrap.map { Int($0 / ps) }
        super.init()
        sprite.anchorPoint = CGPoint(x: align == .left ? 0 : (align == .right ? 1 : 0.5), y: top ? 1 : 0.5)
        addChild(sprite)
        redraw()
    }

    required init?(coder: NSCoder) { fatalError() }

    private func redraw() {
        guard !string.isEmpty else { sprite.isHidden = true; return }
        sprite.isHidden = false
        let t = PixelFont.texture(string, color: col, wrap: wrapPx, align: align)
        sprite.texture = t
        sprite.size = CGSize(width: t.size().width * pxScale, height: t.size().height * pxScale)
        // keep the glyph grid on whole device pixels relative to the node origin
        let ex = -sprite.anchorPoint.x * sprite.size.width, ey = -sprite.anchorPoint.y * sprite.size.height
        sprite.position = CGPoint(x: Layout.snap(ex) - ex, y: Layout.snap(ey) - ey)
    }
}

/// 9-slice pixel-art frame. Children added to the panel are not stretched.
final class PixelPanel: SKNode {
    /// `.panel` = framed window, `.button` = raised bevel with a bottom lip, `.inset` = recessed well.
    enum Style { case panel, button, inset }

    private let sprite: SKSpriteNode
    let size: CGSize
    private(set) var style: Style

    init(size: CGSize, fill: UInt32, border: UInt32, alpha: CGFloat = 1, style: Style = .panel) {
        self.size = size
        self.style = style
        sprite = SKSpriteNode(texture: PixelPanel.texture(style, fill, border))
        super.init()
        sprite.centerRect = CGRect(x: 4.0 / 12, y: 4.0 / 12, width: 4.0 / 12, height: 4.0 / 12)
        sprite.alpha = alpha
        let ts = sprite.texture!.size()
        sprite.xScale = max(size.width, ts.width * 0.67) / ts.width
        sprite.yScale = max(size.height, ts.height * 0.67) / ts.height
        sprite.zPosition = -1
        addChild(sprite)
    }

    required init?(coder: NSCoder) { fatalError() }

    private static func texture(_ style: Style, _ fill: UInt32, _ border: UInt32) -> SKTexture {
        switch style {
        case .panel: return PixelArt.panel(fill: fill, border: border)
        case .button: return PixelArt.buttonFrame(fill: fill)
        case .inset: return PixelArt.insetFrame(fill: fill)
        }
    }

    func setStyle(fill: UInt32, border: UInt32) { sprite.texture = PixelPanel.texture(style, fill, border) }

    func setStyle(_ s: Style, fill: UInt32, border: UInt32) {
        style = s
        sprite.texture = PixelPanel.texture(s, fill, border)
    }
}

func panel(_ size: CGSize, fill: UInt32 = 0x221c30, border: UInt32 = 0x4c4266, alpha: CGFloat = 0.95) -> PixelPanel {
    PixelPanel(size: size, fill: fill, border: border, alpha: alpha)
}

final class ButtonNode: SKNode {
    let size: CGSize
    private let bg: PixelPanel
    let label: TextNode
    var onTap: () -> Void
    var isEnabled = true { didSet { alpha = isEnabled ? 1 : 0.45 } }

    init(_ title: String, size: CGSize, color: UInt32 = 0x3d6bd6, fontSize: CGFloat = 18,
         style: PixelPanel.Style = .button, onTap: @escaping () -> Void) {
        self.size = size
        self.onTap = onTap
        bg = PixelPanel(size: size, fill: color, border: ButtonNode.border(color, style), style: style)
        // the label never outgrows the button: step the pixel size down until it fits
        label = fittedText(title, size: fontSize, maxWidth: size.width - 14)
        super.init()
        label.position = CGPoint(x: 0, y: style == .button ? 2 : 0)
        addChild(bg)
        addChild(label)
    }

    required init?(coder: NSCoder) { fatalError() }

    func setColor(_ c: UInt32) { bg.setStyle(fill: c, border: ButtonNode.border(c, bg.style)) }

    /// Panel-style buttons (cards) get a lighter rim; raised buttons a dark one.
    private static func border(_ c: UInt32, _ style: PixelPanel.Style) -> UInt32 {
        style == .panel ? lighten(c, 0.16) : darken(c, 0.45)
    }

    /// Re-style the frame (e.g. highlight a selected card).
    func setFrame(fill: UInt32, border: UInt32) { bg.setStyle(fill: fill, border: border) }

    /// Press feedback, then the action (touch or controller).
    func activate() {
        run(.sequence([.scale(to: 0.93, duration: 0.05), .scale(to: 1, duration: 0.06)]))
        Audio.shared.play(.select)
        onTap()
    }

    /// `p` is in the parent's coordinate space.
    func hit(_ p: CGPoint) -> Bool {
        guard !isHidden else { return false }
        return abs(p.x - position.x) <= size.width / 2 + 4 && abs(p.y - position.y) <= size.height / 2 + 4
    }
}

func darken(_ c: UInt32, _ f: Double) -> UInt32 {
    let r = Double((c >> 16) & 0xFF) * (1 - f), g = Double((c >> 8) & 0xFF) * (1 - f), b = Double(c & 0xFF) * (1 - f)
    return (UInt32(r) << 16) | (UInt32(g) << 8) | UInt32(b)
}

func lighten(_ c: UInt32, _ f: Double) -> UInt32 {
    func ch(_ v: UInt32) -> UInt32 { UInt32(Double(v) + (255 - Double(v)) * f) }
    return (ch((c >> 16) & 0xFF) << 16) | (ch((c >> 8) & 0xFF) << 8) | ch(c & 0xFF)
}

/// Scene base that routes taps to ButtonNodes.
class MenuBase: SKScene {
    var buttons: [ButtonNode] = []
    private var pressed: ButtonNode?
    private let padFocus = PadFocus()
    var built = false

    override init(size: CGSize) {
        super.init(size: size)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        scaleMode = .resizeFill
        backgroundColor = UIColor(hex: 0x0d0b14)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        Layout.adopt(view)
        Audio.shared.playMusic(MusicSynth.menu)
        if !built { built = true; build() }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard built, size != oldSize else { return }
        removeAllChildren()
        buttons.removeAll()
        build()
    }

    func build() {}

    override func update(_ currentTime: TimeInterval) {
        if let b = padFocus.handle(Gamepad.shared.poll(), buttons: buttons, in: self) { b.activate() }
    }

    func button(_ title: String, at p: CGPoint, size: CGSize, color: UInt32 = 0x3d6bd6, fontSize: CGFloat = 18,
                in parent: SKNode? = nil, style: PixelPanel.Style = .button, onTap: @escaping () -> Void) -> ButtonNode {
        let b = ButtonNode(title, size: size, color: color, fontSize: fontSize, style: style, onTap: onTap)
        b.position = p
        b.zPosition = 50
        (parent ?? self).addChild(b)
        buttons.append(b)
        return b
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        pressed = buttons.first { b in
            guard let par = b.parent else { return false }
            return b.hit(t.location(in: par))
        }
        pressed?.run(.scale(to: 0.93, duration: 0.05))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, let b = pressed, let par = b.parent else { pressed = nil; return }
        b.run(.scale(to: 1, duration: 0.06))
        pressed = nil
        if b.hit(t.location(in: par)) {
            Audio.shared.play(.select)
            b.onTap()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        pressed?.run(.scale(to: 1, duration: 0.06))
        pressed = nil
    }
}

extension SKScene {
    func goTo(_ scene: SKScene) {
        scene.scaleMode = .resizeFill
        view?.presentScene(scene, transition: SKTransition.fade(with: .black, duration: 0.4))
    }
}
