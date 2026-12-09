import Foundation

/// The daily run: everyone plays the same Adventure dungeon each day (same hero, realms, room
/// layouts, foes, blessings and loot) and competes on the rd.daily leaderboard.
/// Days change at 00:00 UTC, when the Game Center daily leaderboard resets.
enum Daily {
    static var today: Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let c = cal.dateComponents([.year, .month, .day], from: Date())
        return c.year! * 10000 + c.month! * 100 + c.day!
    }

    /// Everyone gets the same hero that day, unlocked or not, so scores compare fairly.
    static func hero(_ day: Int) -> HeroDef {
        var g = SeededRNG(seed: UInt64(day))
        return HeroDef.all.randomElement(using: &g)!
    }

    /// e.g. "Dec 9"
    static func label(_ day: Int) -> String {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        return "\(months[max(0, min(11, day / 100 % 100 - 1))]) \(day % 100)"
    }

    static func newRun(day: Int = today) -> RunState {
        let s = RunState(mode: .adventure, hero: hero(day))
        s.daily = day
        var g = s.rng(-1)
        s.biomePlan = Biome.plan(using: &g)
        return s
    }
}

/// Seeded on the daily run, system-random otherwise.
struct RunRNG: RandomNumberGenerator {
    private var seeded: SeededRNG?
    init(seed: UInt64?) { seeded = seed.map { SeededRNG(seed: $0) } }
    mutating func next() -> UInt64 {
        if seeded != nil { return seeded!.next() }
        var sys = SystemRandomNumberGenerator()
        return sys.next()
    }
}

extension RunState {
    /// Random numbers for one decision on this floor. On the daily run they depend only on the day,
    /// the floor and the salts (e.g. which room and wave), so every player meets the same thing
    /// whatever order they explore in.
    func rng(_ salts: Int...) -> RunRNG {
        guard let daily else { return RunRNG(seed: nil) }
        var h = UInt64(daily)
        for s in [depth] + salts {
            var g = SeededRNG(seed: h ^ UInt64(bitPattern: Int64(s)) &* 0x9E37_79B9_7F4A_7C15)
            h = g.next()
        }
        return RunRNG(seed: h)
    }
}
