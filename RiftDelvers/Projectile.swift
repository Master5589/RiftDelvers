import SpriteKit

/// How a projectile moves / behaves each frame (see WeaponMechanics.swift).
enum ShotStyle { case normal, flame, lob, mine, sticky, disc, bubble, orbit, cloud, tesla, rocket, javelin, vortex }

// MARK: - Projectile

final class Projectile {
    let node: SKSpriteNode
    var pos: CGPoint
    var vel: CGPoint
    var damage: Int
    var radius: CGFloat
    var friendly: Bool
    var life: TimeInterval = 2
    var pierce = 0
    var bounce = 0
    var explode: CGFloat = 0
    var homing: CGFloat = 0
    var crit = false
    var effect: StatusEffect = .none
    var knock: CGFloat = 40
    var isWave = false
    var orient = false
    var boomerang = false
    var returning = false
    var age: TimeInterval = 0
    var returnAt: TimeInterval = 0.38
    var hit: Set<ObjectIdentifier> = []
    var dead = false

    // Weapon mechanics
    var style: ShotStyle = .normal
    var color: UInt32 = 0xffffff
    var maxLife: TimeInterval = 1
    var start: CGPoint = .zero          // .lob launch point
    var target: CGPoint = .zero         // .lob landing point
    var flight: TimeInterval = 0        // .lob air time
    var height: CGFloat = 0             // .lob apex / current z
    var bounced = false
    var fuse: TimeInterval = 0          // countdown once armed / stuck / landed (0 = not lit)
    var zone: CGFloat = 0               // cloud / zap / pull radius, or cloud payload radius
    var zoneLife: TimeInterval = 3.5    // lifetime of a cloud payload
    var splitCount = 0                  // bomblets / shards released on detonation or split
    var splitAt: TimeInterval = 0       // .split time
    var curve: CGFloat = 0              // boomerang curve rate (rad/s)
    var tick: TimeInterval = 0
    var cooldowns: [ObjectIdentifier: TimeInterval] = [:]
    weak var stuckTo: Enemy?
    var offset: CGPoint = .zero
    var shadow: SKSpriteNode?
    var effectChance = 1.0              // for per-tick effects (clouds, beams)
    var armed = false                   // mine armed / sticky stuck / lob landed / javelin in a wall
    var fuseTime: TimeInterval = 0      // fuse length used once lit
    var zaps = 0                        // .tesla targets per zap
    var topSpeed: CGFloat = 0           // .rocket cruise speed
    var homingDelay: TimeInterval = 0   // seconds before homing kicks in

    init(tex: SKTexture, pos: CGPoint, vel: CGPoint, damage: Int, friendly: Bool, radius: CGFloat) {
        node = pixelSprite(tex)
        self.pos = pos
        self.vel = vel
        self.damage = damage
        self.friendly = friendly
        self.radius = radius
        node.position = pos
    }
}
