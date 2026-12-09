import SpriteKit

extension Player {
    /// Places and animates the held weapon each frame (aim, melee swing, recoil). Player.updateVisual
    /// calls this right after posing the body; the weapons code owns how weapons are held.
    func updateWeaponPose(_ dt: TimeInterval, isMelee: Bool, arc: CGFloat, left: Bool, sink: CGFloat, lift: CGFloat) {
        var rot = aim
        if isMelee && swing > 0 {
            let t = CGFloat(swing / 0.16)
            rot = aim + swingSide * (t - 0.5) * arc
        } else if isMelee {
            rot = aim + swingSide * -0.5
        }
        weapon.zRotation = rot
        weapon.yScale = left ? -1 : 1
        recoil *= 0.75
        weapon.position = CGPoint(x: 2 - cos(aim) * recoil, y: -sin(aim) * recoil - sink + lift)
    }
}
