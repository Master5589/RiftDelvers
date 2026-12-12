import Foundation

/// The weapon codex: every weapon the player has held, and the sealed ones gems add to the drop pool.
/// Legendary and Mythic weapons start sealed. Daily and seed runs ignore seals (everyone gets the
/// same loot); weapons found there still count as discovered.
enum Codex {
    static let sealedRarity = 4

    static func price(_ w: WeaponDef) -> Int { w.rarity >= 5 ? 240 : 120 }

    static func isSealed(_ w: WeaponDef) -> Bool { w.rarity >= sealedRarity && !Save.unsealed.contains(w.id) }

    /// Weapons left out of the drop pool on normal runs.
    static var sealed: Set<String> { Set(Weapons.all.filter(isSealed).map(\.id)) }

    static func discover(_ w: WeaponDef) {
        guard !Save.discovered.contains(w.id) else { return }
        var d = Save.discovered
        d.insert(w.id)
        Save.discovered = d
    }

    /// Spends the gems and adds the weapon to the drop pool. False if it can't be afforded.
    @discardableResult
    static func unseal(_ w: WeaponDef) -> Bool {
        guard isSealed(w), Save.gems >= price(w) else { return false }
        Save.gems -= price(w)
        var u = Save.unsealed
        u.insert(w.id)
        Save.unsealed = u
        return true
    }
}

extension RunState {
    /// Sealed weapons don't drop on normal runs; seeded runs use the full pool so they match for everyone.
    var sealedWeapons: Set<String> { seed == nil ? Codex.sealed : [] }
}
