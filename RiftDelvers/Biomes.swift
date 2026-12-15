import Foundation

/// The visual + monster theme of a stage. `stage` (RunState) is the difficulty tier; `biome` is
/// where that tier takes place. Each run picks one biome per realm tier, so realm 1 can be the
/// Mossy Crypt one run and the Sunken Grotto the next.
enum Biome {
    // The original four (index 3 is the Rift Core finale).
    static let crypt = 0, frost = 1, forge = 2, rift = 3
    // Alternate realms: grotto shares tier 0 with the crypt, ruins tier 1 with frost, spire tier 2 with the forge.
    static let grotto = 4, ruins = 5, spire = 6
    static let count = 7

    static let names = ["Mossy Crypt", "Frost Hollow", "Ember Forge", "Rift Core",
                        "Sunken Grotto", "Sunscorch Ruins", "Storm Spire"]

    /// Biomes that can host each realm tier (stage 0, 1, 2, 3). The ruins and spire are left out until
    /// they have their own tiles and monsters (the grotto has its own now): for now they borrow the base
    /// realm's (see Biome.base), so a "Sunscorch Ruins" banner would open onto ice and frost slimes.
    /// Add each back to its tier when it's ready.
    static let tiers: [[Int]] = [[crypt, grotto], [frost], [forge], [rift]]

    /// Which biome's tiles to draw: its own once it has them (the grotto), otherwise its base biome's.
    static func art(_ b: Int) -> Int { b == grotto ? grotto : base(b) }

    /// The original biome (0...3) a newer biome falls back to in any table that has no entry for it yet.
    static func base(_ b: Int) -> Int { b >= 0 && b < 4 ? b : [crypt, frost, forge][max(0, b - 4) % 3] }

    static func name(_ b: Int) -> String { names[max(0, min(b, names.count - 1))] }

    /// One biome per tier, chosen when a run starts. Debug: RD_BIOME=<id> puts every realm tier in that biome.
    static func plan() -> [Int] {
        var g = SystemRandomNumberGenerator()
        return plan(using: &g)
    }

    static func plan<G: RandomNumberGenerator>(using g: inout G) -> [Int] {
        if let forced = Debug.env["RD_BIOME"].flatMap(Int.init), forced >= 0, forced < count {
            return tiers.map { $0 == [rift] ? rift : forced }
        }
        return tiers.map { $0.randomElement(using: &g)! }
    }
}
