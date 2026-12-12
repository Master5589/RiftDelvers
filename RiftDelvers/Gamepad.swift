import GameController
import SpriteKit

/// Game controller and keyboard input. The active scene polls it once per frame.
///   Left stick / d-pad  move, and move the highlight in menus
///   A or right trigger  attack (hold), interact, press the highlighted button
///   X or left trigger   skill          Y or a shoulder button  swap weapon
///   Menu                pause / resume B                       resume from pause
/// Keyboard (iPad keyboards, and the Mac): WASD or arrows move, Space / J / Return attack and press,
/// K / E / Shift skill, Q / Tab swap, Esc or P pause (Esc also resumes).
final class Gamepad {
    static let shared = Gamepad()

    enum Button { case attack, skill, swap, pause, back, up, down, left, right }

    struct Frame {
        var active = false             // a controller is connected
        var move = CGPoint.zero        // length 0...1
        var attack = false             // held
        var pressed: Set<Button> = []  // went down this frame
    }

    private var held: Set<Button> = []
    private var virtualPad: GCVirtualController?

    var isConnected: Bool { pad != nil }
    /// Prompts name keys rather than touch controls (on a Mac, where there is no touch screen).
    var prefersKeyboard: Bool { pad == nil && ProcessInfo.processInfo.isiOSAppOnMac }

    private var pad: GCExtendedGamepad? {
        virtualPad?.controller?.extendedGamepad ?? GCController.current?.extendedGamepad
            ?? GCController.controllers().lazy.compactMap(\.extendedGamepad).first
    }

    func poll() -> Frame {
        let keys = GCKeyboard.coalesced?.keyboardInput
        guard pad != nil || keys != nil else { held = []; return Frame() }
        var move = CGPoint.zero
        var now: Set<Button> = []
        if let pad {
            let stick = CGPoint(x: CGFloat(pad.leftThumbstick.xAxis.value), y: CGFloat(pad.leftThumbstick.yAxis.value))
            let dpad = CGPoint(x: CGFloat(pad.dpad.xAxis.value), y: CGFloat(pad.dpad.yAxis.value))
            move = stick.length > 0.18 ? stick : dpad      // dead zone
            if pad.buttonA.isPressed || pad.rightTrigger.isPressed { now.insert(.attack) }
            if pad.buttonX.isPressed || pad.leftTrigger.isPressed { now.insert(.skill) }
            if pad.buttonY.isPressed || pad.leftShoulder.isPressed || pad.rightShoulder.isPressed { now.insert(.swap) }
            if pad.buttonMenu.isPressed { now.insert(.pause) }
            if pad.buttonB.isPressed { now.insert(.back) }
        }
        if let keys {
            func down(_ codes: GCKeyCode...) -> Bool { codes.contains { keys.button(forKeyCode: $0)?.isPressed == true } }
            let kx: CGFloat = (down(.keyD, .rightArrow) ? 1 : 0) - (down(.keyA, .leftArrow) ? 1 : 0)
            let ky: CGFloat = (down(.keyW, .upArrow) ? 1 : 0) - (down(.keyS, .downArrow) ? 1 : 0)
            if kx != 0 || ky != 0 { move = CGPoint(x: kx, y: ky) }
            if down(.spacebar, .keyJ, .returnOrEnter) { now.insert(.attack) }
            if down(.keyK, .keyE, .leftShift, .rightShift) { now.insert(.skill) }
            if down(.keyQ, .tab) { now.insert(.swap) }
            if down(.escape, .keyP) { now.insert(.pause) }
            if down(.escape) { now.insert(.back) }
        }
        if move.length > 1 { move = move.normalized }
        if move.y > 0.6 { now.insert(.up) }
        if move.y < -0.6 { now.insert(.down) }
        if move.x < -0.6 { now.insert(.left) }
        if move.x > 0.6 { now.insert(.right) }

        let frame = Frame(active: true, move: move, attack: now.contains(.attack), pressed: now.subtracting(held))
        held = now
        return frame
    }

    /// Debug (RD_VPAD=1): an on-screen virtual controller, to try controller input in the Simulator.
    func connectVirtualPad() {
        let config = GCVirtualController.Configuration()
        config.elements = [GCInputLeftThumbstick, GCInputButtonA, GCInputButtonB, GCInputButtonX, GCInputButtonY]
        let v = GCVirtualController(configuration: config)
        v.connect()
        virtualPad = v
    }
}

/// Moves a highlight between buttons with the stick or d-pad; A presses the highlighted one.
/// Nothing is highlighted until the controller is used, so touch players never see it.
final class PadFocus {
    private weak var current: ButtonNode?
    private let frame = SKNode()

    /// Returns the button to press when A is pressed.
    func handle(_ f: Gamepad.Frame, buttons: [ButtonNode], in space: SKNode) -> ButtonNode? {
        guard f.active, !f.pressed.isEmpty else { return nil }
        let usable = buttons.filter { $0.isEnabled && !$0.isHidden && $0.parent != nil }
        guard let first = usable.first else { return nil }
        guard let cur = current, usable.contains(where: { $0 === cur }) else {
            focus(first)
            return nil
        }
        if f.pressed.contains(.attack) { return cur }
        let dirs: [(Gamepad.Button, CGPoint)] = [(.up, CGPoint(x: 0, y: 1)), (.down, CGPoint(x: 0, y: -1)),
                                                 (.left, CGPoint(x: -1, y: 0)), (.right, CGPoint(x: 1, y: 0))]
        for (b, d) in dirs where f.pressed.contains(b) {
            if let next = nearest(from: cur, toward: d, among: usable, in: space) { focus(next) }
        }
        return nil
    }

    private func nearest(from cur: ButtonNode, toward d: CGPoint, among list: [ButtonNode], in space: SKNode) -> ButtonNode? {
        let c = center(cur, in: space)
        var best: ButtonNode?
        var bestScore = CGFloat.greatestFiniteMagnitude
        for b in list where b !== cur {
            let v = center(b, in: space) - c
            let along = v.x * d.x + v.y * d.y
            let across = abs(v.x * d.y - v.y * d.x)
            guard along > 4, across < along * 2.5 else { continue }   // roughly in that direction
            let score = along + across * 2
            if score < bestScore { bestScore = score; best = b }
        }
        return best
    }

    private func center(_ b: ButtonNode, in space: SKNode) -> CGPoint {
        b.parent.map { $0.convert(b.position, to: space) } ?? b.position
    }

    private func focus(_ b: ButtonNode) {
        current = b
        Audio.shared.play(.select, volume: 0.5)
        // a sibling rather than a child, so it shows even on see-through buttons (hero cards)
        frame.removeAllChildren()
        frame.removeFromParent()
        let c = UIColor(hex: 0xf2c94c), t: CGFloat = 2
        let w = b.size.width + 6, h = b.size.height + 6
        for (s, p) in [(CGSize(width: w + t, height: t), CGPoint(x: 0, y: h / 2)), (CGSize(width: w + t, height: t), CGPoint(x: 0, y: -h / 2)),
                       (CGSize(width: t, height: h), CGPoint(x: -w / 2, y: 0)), (CGSize(width: t, height: h), CGPoint(x: w / 2, y: 0))] {
            let r = SKSpriteNode(color: c, size: s)
            r.position = p
            frame.addChild(r)
        }
        frame.position = b.position
        frame.zPosition = b.zPosition + 1
        frame.removeAllActions()
        frame.alpha = 1
        frame.run(.repeatForever(.sequence([.fadeAlpha(to: 0.4, duration: 0.45), .fadeAlpha(to: 1, duration: 0.45)])))
        b.parent?.addChild(frame)
    }
}
