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

    /// The first daily run of the day is the ranked one (it uses up the attempt as it starts);
    /// the rest are practice on the same dungeon.
    static func newRun(day: Int = today) -> RunState {
        let s = seededRun(seed: UInt64(day), hero: hero(day))
        s.daily = day
        s.ranked = Save.rankedDay != day
        if s.ranked { Save.rankedDay = day }
        return s
    }

    /// An Adventure run whose whole dungeon follows from `seed` (the daily run and seed codes).
    static func seededRun(seed: UInt64, hero: HeroDef) -> RunState {
        let s = RunState(mode: .adventure, hero: hero)
        s.seed = seed
        var g = s.rng(-1)
        s.biomePlan = Biome.plan(using: &g)
        return s
    }

    static var rankedAttemptLeft: Bool { Save.rankedDay != today }

    /// Records the ranked attempt's score and the streak of days in a row with one.
    static func recordRanked(day: Int, score: Int) {
        Save.dailyDay = day
        Save.dailyBest = score
        if Save.streakDay == day { return }
        Save.dailyStreak = Save.streakDay == dayBefore(day) ? Save.dailyStreak + 1 : 1
        Save.streakDay = day
    }

    static func dayBefore(_ day: Int) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        guard let d = cal.date(from: DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100)),
              let prev = cal.date(byAdding: .day, value: -1, to: d) else { return day - 1 }
        let c = cal.dateComponents([.year, .month, .day], from: prev)
        return c.year! * 10000 + c.month! * 100 + c.day!
    }

    /// A spoiler-free result to paste to friends: one square per floor, grouped by realm.
    static func shareText(_ s: RunState, victory: Bool, score: Int) -> String {
        var title = "Rift Delvers"
        if let day = s.daily { title += " · Daily \(label(day))" + (s.ranked ? "" : " (practice)") }
        else if let seed = s.seed { title += " · Seed \(SeedCode.string(seed))" }
        else { title += " · \(s.modeName)" }
        var floors = ""
        for i in 0..<s.floorsCleared {
            if i > 0 && i % 5 == 0 { floors += " " }
            floors += i % 5 == 4 || i >= 15 ? "👑" : "🟩"
        }
        floors += victory ? "🏆" : "💀"
        let t = Int(s.playTime)
        var lines = [title,
                     "\(s.hero.name) · " + (victory ? "cleared the rift" : "fell at \(s.floorName) \(s.biomeName)"),
                     floors,
                     "\(s.kills) foes · \(t / 60):\(String(format: "%02d", t % 60)) · score \(score)"]
        if s.seed != nil && s.daily == nil { lines.append("Same dungeon: enter code \(SeedCode.string(s.seed!)) in SEED RUN") }
        return lines.joined(separator: "\n")
    }
}

/// Six-letter codes for seeded runs, so friends can play the same dungeon. Crockford base 32:
/// no I, L, O or U, and typing those (or lower case) still works.
enum SeedCode {
    private static let digits = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
    static let length = 6
    static let count: UInt64 = 1 << 30   // 32^6

    static func string(_ seed: UInt64) -> String {
        var v = seed % count, out = ""
        for _ in 0..<length { out = String(digits[Int(v % 32)]) + out; v /= 32 }
        return out
    }

    static func parse(_ text: String) -> UInt64? {
        let cleaned = text.uppercased().filter { !$0.isWhitespace && $0 != "-" }
        guard cleaned.count == length else { return nil }
        var v: UInt64 = 0
        for ch in cleaned {
            let c: Character = ch == "O" ? "0" : (ch == "I" || ch == "L" ? "1" : ch)
            guard let i = digits.firstIndex(of: c) else { return nil }
            v = v * 32 + UInt64(i)
        }
        return v
    }

    static func random() -> UInt64 { UInt64.random(in: 0..<count) }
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
    /// Random numbers for one decision on this floor. On a seeded run (daily or seed code) they depend
    /// only on the seed, the floor and the salts (e.g. which room and wave), so every player meets the
    /// same thing whatever order they explore in.
    func rng(_ salts: Int...) -> RunRNG {
        guard let seed else { return RunRNG(seed: nil) }
        var h = seed
        for s in [depth] + salts {
            var g = SeededRNG(seed: h ^ UInt64(bitPattern: Int64(s)) &* 0x9E37_79B9_7F4A_7C15)
            h = g.next()
        }
        return RunRNG(seed: h)
    }
}
