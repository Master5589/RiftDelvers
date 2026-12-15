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

    /// The day's first daily run is the ranked one: everyone meets the dungeon blind, and the attempt is
    /// used up as it starts. Later runs that day are practice: they never count and pay no gems.
    static func newRun(day: Int = today) -> RunState {
        let s = seededRun(seed: UInt64(day), hero: hero(day))
        s.daily = day
        if s.dailyRule == .glassCannon { s.maxHP = max(2, s.maxHP / 2); s.hp = s.maxHP }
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

    /// Days in a row with a ranked daily, still alive if the last one was today or yesterday.
    static var currentStreak: Int {
        let t = today
        return Save.streakDay == t || Save.streakDay == dayBefore(t) ? Save.dailyStreak : 0
    }

    /// When the next daily starts (00:00 UTC), e.g. "5h 12m (4:00 PM)" in the player's own time.
    static func nextDailyText(now: Date = Date()) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let next = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0, second: 0), matchingPolicy: .nextTime) ?? now
        let mins = max(0, Int(next.timeIntervalSince(now)) / 60)
        let f = DateFormatter()
        f.timeStyle = .short
        f.dateStyle = .none
        // iOS puts a narrow no-break space before "PM", which the pixel font can't draw
        let time = f.string(from: next).replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " ")
        return "\(mins / 60)h \(String(format: "%02d", mins % 60))m (\(time))"
    }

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

/// The daily's twist, so each day feels like its own event and not just a fixed dungeon.
enum DailyRule: Int, CaseIterable {
    case none, armory, goldRush, eliteHunt, glassCannon, treasure, quickstep, bargain, riftSurge

    /// The rules come round in shuffled cycles of nine days, one of them a plain day with no rule, so
    /// no rule repeats within a cycle. Normal and seed runs have none.
    static func forDay(_ day: Int) -> DailyRule {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let date = cal.date(from: DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100)) ?? Date(timeIntervalSince1970: 0)
        let n = Int(date.timeIntervalSince1970 / 86400)
        var g = SeededRNG(seed: UInt64(n / allCases.count) ^ 0xD411_7E5E)
        return allCases.shuffled(using: &g)[n % allCases.count]
    }

    var title: String {
        ["Plain Day", "Armory", "Gold Rush", "Elite Hunt", "Glass Cannon", "Treasure Trove", "Quickstep", "Bargain Day", "Rift Surge"][rawValue]
    }
    var desc: String {
        ["No twist today", "Reward chests hold weapons", "Double gold, but armor never recharges", "Elites are 3x as common",
         "+40% damage, half max HP", "Twice as many reward chests", "Everyone moves 25% faster", "Shop prices are halved",
         "The rift shifts twice on every floor"][rawValue]
    }

    var chestBoost: Double { self == .treasure ? 2 : 1 }
    var goldBoost: Double { self == .goldRush ? 2 : 1 }
    var armorRegen: Bool { self != .goldRush }
    var eliteBoost: Double { self == .eliteHunt ? 3 : 1 }
    var damageBoost: Double { self == .glassCannon ? 1.4 : 1 }
    var speedBoost: CGFloat { self == .quickstep ? 1.25 : 1 }
    var priceCut: Double { self == .bargain ? 0.5 : 1 }
    var shiftsPerFloor: Int { self == .riftSurge ? 2 : 1 }
}

extension RunState {
    /// The daily's rule; on other runs (and the daily's plain day) `.none`.
    var dailyRule: DailyRule { daily.map(DailyRule.forDay) ?? .none }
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
