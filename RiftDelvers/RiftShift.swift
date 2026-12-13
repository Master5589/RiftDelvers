import SpriteKit

/// The rift shift, the thing Rift Delvers does that other dungeon crawlers don't: once you've cleared
/// half a floor's fights, the rift moves under you. A room you already cleared tears open into a
/// breach full of rift foes (worth a blessing if you seal it), and a pair of rift gates opens between
/// where you stand and the breach. The map you had mapped is no longer the map.
/// On a seeded run which room breaches follows the seed (among the rooms you've cleared).
extension GameScene {
    func riftRoomCleared(_ r: Room) {
        if r.breach {
            r.breach = false
            hud.banner("BREACH SEALED", sub: "The rift offers a blessing", color: UIColor(hex: 0xff8ae8))
            after(1.2) { [weak self] in self?.presentBuffChoice() }
            return
        }
        guard !riftShifted, !state.isBossFloor, r.type == .combat else { return }
        let fights = level.rooms.filter { $0.type == .combat }
        guard fights.filter(\.cleared).count >= max(2, (fights.count + 1) / 2) else { return }
        riftShifted = true
        after(1.4) { [weak self] in self?.riftShift(from: r) }
    }

    private func riftShift(from cleared: Room) {
        guard !gameOver, encounter == nil else { riftShifted = false; return }
        var g = state.rng(11)
        let here = currentRoom ?? cleared
        // the breach: a cleared fight away from the player, picked in a seeded order
        let candidates = level.rooms.filter { $0.type == .combat && $0.cleared && $0 !== here }.shuffled(using: &g)
        guard let breach = candidates.max(by: { $0.center.dist(player.pos) < $1.center.dist(player.pos) }) else { return }
        breach.cleared = false
        breach.breach = true

        Audio.shared.play(.roar)
        Haptics.big()
        shake(14)
        let flash = SKSpriteNode(color: UIColor(hex: 0xff5ad8), size: CGSize(width: size.width * 2, height: size.height * 2))
        flash.alpha = 0.35
        flash.zPosition = -1
        flash.run(.sequence([.fadeOut(withDuration: 0.6), .removeFromParent()]))
        hud.addChild(flash)
        hud.banner("THE RIFT SHIFTS", sub: "A breach tore open. Seal it for a blessing.", color: UIColor(hex: 0xff5ad8))
        for _ in 0..<3 { burst(at: breach.center + CGPoint(x: rnd(-60, 60), y: rnd(-40, 40)), color: UIColor(hex: 0xff5ad8), count: 16, speed: 200, size: 5) }

        // a pair of gates: one beside the player, one at the breach
        let a = level.randomFloor(in: here, awayFrom: player.pos, minDist: 50, margin: 2, using: &g)
        let far = breach.worldPoint(0.5, 0.25)
        addInteractable(.riftGate(to: far), at: a)
        addInteractable(.riftGate(to: a), at: far)
        for p in [a, far] { burst(at: p, color: UIColor(hex: 0xff8ae8), count: 20, speed: 160) }
        hud.minimap.update(level, current: currentRoom)
        showTip("rift", "The rift shifts once a floor. Breaches hold rift foes and a blessing.")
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
