import SpriteKit

/// The four kinds of breach a rift shift can open. Which one follows the floor's seed.
enum BreachKind: Int, CaseIterable {
    /// Two waves of rift foes.
    case horde
    /// One wave, every foe an elite; leaves a heart as well.
    case elite
    /// Two waves of rift foes; sealed within `timeLimit` it also pays gold and energy.
    case timed
    /// One wave of the realm's own foes, guarding a pile of gold.
    case treasure

    static let timeLimit: TimeInterval = 45

    var waves: Int { self == .horde || self == .timed ? 2 : 1 }
    var riftFoes: Bool { self != .treasure }
    var eliteBoost: Double { self == .elite ? 100 : 2 }
    var name: String { ["BREACH", "ELITE BREACH", "UNSTABLE BREACH", "TREASURE BREACH"][rawValue] }
    var line: String {
        ["Rift foes pour through.", "Rift champions wait inside.",
         "Seal it within \(Int(BreachKind.timeLimit))s for a bonus.", "Something glitters inside."][rawValue]
    }
}

/// The rift shift, the thing Rift Delvers does that other dungeon crawlers don't. A meter under the
/// minimap fills as you clear fights; at half the floor's fights the rift moves under you. One of the
/// floor's fight rooms (already cleared or not) tears open into a breach, and a pair of rift gates opens
/// between where you stand and it. Sealing it pays a blessing on floors that didn't open with one
/// (2 and 4), a weapon otherwise, so a floor never gives more than one blessing. On Rift Surge days
/// it shifts twice a floor. On a seeded run the room and the kind of breach follow the seed.
extension GameScene {
    private var shiftsAllowed: Int { state.isBossFloor ? 0 : state.dailyRule.shiftsPerFloor }
    private var fights: [Room] { level.rooms.filter { $0.type == .combat } }

    /// Fights cleared before shift number `k` (0-based): evenly spaced, half the floor for a single shift.
    private func shiftThreshold(_ k: Int) -> Int {
        max(2, Int((Double(fights.count * (k + 1)) / Double(shiftsAllowed + 1)).rounded(.up)))
    }

    private var openBreach: Room? { level.rooms.first { $0.breach != nil && !$0.cleared } }

    func riftRoomCleared(_ r: Room) {
        if let kind = r.breach {
            sealBreach(r, kind)
            return
        }
        guard riftShifts < shiftsAllowed, r.type == .combat,
              fights.filter(\.cleared).count >= shiftThreshold(riftShifts) else { return }
        riftShifts += 1
        after(1.4) { [weak self] in self?.riftShift(from: r) }
    }

    private func riftShift(from cleared: Room) {
        guard !gameOver, encounter == nil else { riftShifts -= 1; return }
        var g = state.rng(11, riftShifts)
        let here = currentRoom ?? cleared
        // the first fight room in the floor's seeded order that isn't where the player stands or an open
        // breach, so on a daily everyone's breach is the same room (cleared or not)
        guard let breach = fights.shuffled(using: &g).first(where: { $0 !== here && ($0.breach == nil || $0.cleared) }) else { return }
        let kind = BreachKind.allCases.randomElement(using: &g)!
        breach.cleared = false
        breach.breach = kind
        breachClock = 0

        Audio.shared.play(.roar)
        Haptics.big()
        shake(14)
        let flash = SKSpriteNode(color: UIColor(hex: 0xff5ad8), size: CGSize(width: size.width * 2, height: size.height * 2))
        flash.alpha = 0.35
        flash.zPosition = -1
        flash.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()]))
        hud.addChild(flash)
        hud.banner("THE RIFT SHIFTS", sub: "\(kind.name.capitalized): \(kind.line) Seal it for \(breachPrize).", color: UIColor(hex: 0xff5ad8))
        for _ in 0..<3 { burst(at: breach.center + CGPoint(x: rnd(-60, 60), y: rnd(-40, 40)), color: UIColor(hex: 0xff5ad8), count: 16, speed: 200, size: 5) }

        // a pair of gates: one beside the player, one at the breach
        let a = level.randomFloor(in: here, awayFrom: player.pos, minDist: 50, margin: 2, using: &g)
        let far = breach.worldPoint(0.5, 0.25)
        addInteractable(.riftGate(to: far), at: a)
        addInteractable(.riftGate(to: a), at: far)
        for p in [a, far] { burst(at: p, color: UIColor(hex: 0xff8ae8), count: 20, speed: 160) }
        hud.minimap.update(level, current: currentRoom)
        showTip("rift", "The rift shifts as you clear rooms. Watch the meter under the map.")
    }

    /// One blessing per floor at most: floors 1 and 3 open with one, so their breaches give a weapon.
    private var breachPrize: String { state.offersBlessingOnArrival ? "a weapon" : "a blessing" }

    private func sealBreach(_ r: Room, _ kind: BreachKind) {
        let inTime = kind == .timed && breachClock <= BreachKind.timeLimit
        Save.breachesSealed += 1
        hud.banner("BREACH SEALED", sub: inTime ? "In time: the rift pays extra" : "The rift offers \(breachPrize)", color: UIColor(hex: 0xff8ae8))
        let spot = r.worldPoint(0.5, 0.45)
        switch kind {
        case .elite: dropPickup(.health, value: 2, at: spot)
        case .treasure: for _ in 0..<14 { dropPickup(.coin, value: 1, at: spot) }
        case .timed where inTime:
            for _ in 0..<8 { dropPickup(.coin, value: 1, at: spot) }
            for _ in 0..<5 { dropPickup(.energy, value: 4, at: spot) }
        default: break
        }
        for p in pickups { p.magnet = true }
        if state.offersBlessingOnArrival {
            addInteractable(.weaponChest, at: spot)
        } else {
            after(1.2) { [weak self] in self?.presentBuffChoice() }
        }
    }

    // MARK: - Meter

    func updateRiftMeter(_ dt: TimeInterval) {
        if riftMeter == nil {
            let m = RiftMeter()
            m.position = CGPoint(x: 0, y: -hud.minimap.span / 2 - 6)
            hud.minimap.addChild(m)
            riftMeter = m
        }
        guard let m = riftMeter else { return }
        if let r = encounter, r.breach == .timed { breachClock += dt }
        if let b = openBreach {
            if b.breach == .timed && encounter === b {
                m.show("BREACH \(max(0, Int(BreachKind.timeLimit - breachClock)))S", fill: 1, alert: true)
            } else {
                m.show("BREACH", fill: 1, alert: true)
            }
        } else if riftShifts < shiftsAllowed {
            let need = shiftThreshold(riftShifts), done = fights.filter(\.cleared).count
            let prev = riftShifts == 0 ? 0 : shiftThreshold(riftShifts - 1)
            m.show("RIFT", fill: CGFloat(done - prev) / CGFloat(max(1, need - prev)), alert: false)
        } else {
            m.show(shiftsAllowed == 0 ? "" : "RIFT CALM", fill: 0, alert: false)
        }
    }

    func stepThroughGate(_ gate: Interactable, to dest: CGPoint) {
        Audio.shared.play(.portal, volume: 0.7)
        burst(at: player.pos, color: UIColor(hex: 0xff5ad8), count: 18, speed: 160)
        let landing = dest + CGPoint(x: 0, y: -34)
        player.pos = level.collides(landing, player.radius) ? dest : landing
        player.node.position = player.pos
        player.invuln = max(player.invuln, 0.6)
        camFocus = player.pos
        burst(at: player.pos, color: UIColor(hex: 0xff8ae8), count: 18, speed: 160)
        clearInput()
    }
}

/// The bar under the minimap: how close the rift is to shifting, then the open breach.
final class RiftMeter: SKNode {
    private static let width: CGFloat = 72
    private let label = TextNode("", size: 8, color: UIColor(hex: 0xff8ae8))
    private let fill = SKSpriteNode(color: UIColor(hex: 0xff5ad8), size: CGSize(width: RiftMeter.width, height: 4))
    private var last: (String, Int, Bool) = ("?", -1, false)

    override init() {
        super.init()
        let back = SKSpriteNode(color: UIColor(hex: 0x2a1430), size: CGSize(width: RiftMeter.width + 2, height: 6))
        back.position = CGPoint(x: 0, y: -12)
        addChild(back)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -RiftMeter.width / 2, y: -12)
        addChild(fill)
        addChild(label)
    }

    required init?(coder: NSCoder) { fatalError() }

    func show(_ text: String, fill f: CGFloat, alert: Bool) {
        let steps = Int((max(0, min(1, f)) * RiftMeter.width / K.px).rounded())
        guard last.0 != text || last.1 != steps || last.2 != alert else { return }
        last = (text, steps, alert)
        isHidden = text.isEmpty
        label.text = text
        fill.xScale = CGFloat(steps) * K.px / RiftMeter.width
        removeAction(forKey: "pulse")
        alpha = 1
        if alert { run(.repeatForever(.sequence([.fadeAlpha(to: 0.45, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])), withKey: "pulse") }
    }
}
