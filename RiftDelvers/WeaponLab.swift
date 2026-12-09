import SpriteKit

/// Debug aid for checking weapons in combat. Launch with RD_WEAPONLAB=1 (plus RD_SCREEN=game RD_AUTOPLAY=1 RD_GOD=1
/// RD_WEAPON=<id>): a pack of enemies spawns in the player's room whenever none are alive, so the bot fights at once.
enum WeaponLab {
    static let enabled = ProcessInfo.processInfo.environment["RD_WEAPONLAB"] == "1"
    static var timer: TimeInterval = 1.5
}

extension GameScene {
    func weaponLabTick(_ dt: TimeInterval) {
        guard WeaponLab.enabled, !gameOver, !enemies.contains(where: { !$0.dead }) else { return }
        WeaponLab.timer -= dt
        guard WeaponLab.timer <= 0 else { return }
        WeaponLab.timer = 2
        let room = currentRoom ?? level.rooms.min { $0.center.dist(player.pos) < $1.center.dist(player.pos) }
        guard let room else { return }
        let pool = Enemies.pool(biome: state.biome)
        for _ in 0..<5 {
            spawnEnemy(pool.randomElement()!, at: level.randomFloor(in: room, awayFrom: player.pos, minDist: 90), room: room, elite: false)
        }
    }
}
