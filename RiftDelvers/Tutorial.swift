import SpriteKit

extension GameScene {
    /// What the app opens on: a run iOS closed resumes; the very first launch goes straight into
    /// a coached run instead of the menu; otherwise the main menu.
    static func launchScene(size: CGSize) -> SKScene {
        let firstLaunch = !Save.tutorialDone && Save.runs == 0
        if let saved = RunSave.load() {
            let g = GameScene(size: size, state: saved)
            if firstLaunch && saved.depth == 0 { g.tutorialStep = 0 }
            // say why the floor restarted, once nothing (like the blessing choice) is covering the screen
            let note = SKAction.run { [weak g] in
                guard let g, g.modal == nil else { return }
                g.removeAction(forKey: "resumeNote")
                g.hud.toast("Run resumed from the start of this floor")
            }
            g.run(.sequence([.wait(forDuration: 1), .repeatForever(.sequence([note, .wait(forDuration: 0.25)]))]), withKey: "resumeNote")
            return g
        }
        if firstLaunch {
            let g = GameScene(size: size, state: RunState(mode: .adventure, hero: HeroDef.get(Save.selectedHero)))
            g.tutorialStep = 0
            return g
        }
        return MenuScene(size: size)
    }

    /// Teaches one control at a time; each step ends when the player has done it.
    func updateTutorial(_ dt: TimeInterval) {
        guard let step = tutorialStep, !gameOver else { return }
        let pad = Gamepad.shared.isConnected, keys = Gamepad.shared.prefersKeyboard
        switch step {
        case 0:
            hud.coach(pad ? "Move with the left stick" : keys ? "Move with WASD or the arrow keys" : "Drag on the left side to move", target: .joystick)
            if moveVec.length > 0.2 { tutorialClock += dt }
            if tutorialClock > 0.8 { nextTutorialStep() }
        case 1:
            hud.coach(pad ? "Hold A or the right trigger to attack" : keys ? "Hold Space to attack" : "Hold the right side to attack", target: .attack)
            if attackHeld { tutorialClock += dt }
            if tutorialClock > 0.4 { nextTutorialStep() }
        case 2:
            hud.coach(pad ? "Press X to use your skill" : keys ? "Press K or E to use your skill" : "Tap the blue button to use your skill", target: .skill)
            if player.skillCD > 0 { nextTutorialStep() }
        case 3:
            nextTutorialStep()
            if state.mode == .adventure { presentBuffChoice() }
        case 4:
            hud.coach("Walk through a door to find foes")
            if encounter != nil || (currentRoom.map { $0.type != .start } ?? false) { nextTutorialStep() }
        case 5:
            // energy is the ammo: a new player who runs dry otherwise won't know why attacks stop
            hud.coach("Attacks use energy (the blue bar). Foes drop orbs to refill it.")
            tutorialClock += dt
            if tutorialClock > 5 { nextTutorialStep() }
        default:
            hud.coach("Clear each room, then find the portal")
            tutorialClock += dt
            if tutorialClock > 6 {
                hud.coach(nil)
                tutorialStep = nil
            }
        }
    }

    /// Tips for things the first run reaches later than the tutorial: each shows once per install.
    func showTip(_ key: String, _ text: String, target: HUD.CoachTarget? = nil) {
        guard tutorialStep == nil, !Save.defaults.bool(forKey: "tip." + key) else { return }
        Save.defaults.set(true, forKey: "tip." + key)
        tip = (text, target, 5)
    }

    func updateTip(_ dt: TimeInterval) {
        guard var t = tip else { return }
        hud.coach(t.text, target: t.target)
        t.time -= dt
        tip = t.time > 0 ? t : nil
        if tip == nil { hud.coach(nil) }
    }

    private func nextTutorialStep() {
        tutorialStep = (tutorialStep ?? 0) + 1
        tutorialClock = 0
        hud.coach(nil)
        if tutorialStep == 5 { Save.tutorialDone = true }
        Audio.shared.play(.select)
    }
}
