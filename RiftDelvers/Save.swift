import Foundation

/// Saved data. Progress (gems, unlocks, stats, codex, achievements, daily record) is mirrored to iCloud
/// key-value storage, so it follows the player to a new device; settings stay on each device.
///
/// Devices merge without losing progress: totals take the larger value, sets are combined, and the
/// daily record follows the later day. Gems are kept as two totals (earned and spent) for that reason.
enum Save {
    static var defaults = UserDefaults.standard
    /// iCloud key-value storage; nil turns syncing off (unit tests).
    static var cloud: NSUbiquitousKeyValueStore? = .default
    /// Posted when progress arrives from another device, so an open menu can redraw.
    static let changed = Notification.Name("SaveChanged")

    // MARK: Progress (synced)

    static var gems: Int {
        get { gemsEarned - gemsSpent }
        set {
            let delta = newValue - gems
            if delta > 0 { gemsEarned += delta } else { gemsSpent -= delta }
        }
    }
    static var gemsEarned: Int { get { int("gemsEarned") } set { put("gemsEarned", newValue) } }
    static var gemsSpent: Int { get { int("gemsSpent") } set { put("gemsSpent", newValue) } }
    static var unlocked: Set<String> {
        get { Set(defaults.stringArray(forKey: "unlocked") ?? ["warden", "ranger"]) }
        set { put("unlocked", newValue.sorted()) }
    }
    static var runs: Int { get { int("runs") } set { put("runs", newValue) } }
    static var victories: Int { get { int("wins") } set { put("wins", newValue) } }
    static var genesisVictories: Int { get { int("gwins") } set { put("gwins", newValue) } }
    static var totalKills: Int { get { int("kills") } set { put("kills", newValue) } }
    static var totalTrials: Int { get { int("trials") } set { put("trials", newValue) } }
    static var bestDepth: Int { get { int("best") } set { put("best", newValue) } }
    static var tutorialDone: Bool { get { defaults.bool(forKey: "tutorial") } set { put("tutorial", newValue) } }
    /// The ranked daily attempt's score, and its day (yyyymmdd).
    static var dailyDay: Int { get { int("dailyDay") } set { put("dailyDay", newValue) } }
    static var dailyBest: Int { get { int("dailyBest") } set { put("dailyBest", newValue) } }
    /// The last day whose ranked daily attempt was started (one per day).
    static var rankedDay: Int { get { int("rankedDay") } set { put("rankedDay", newValue) } }
    /// Days in a row with a finished ranked daily, ending on streakDay.
    static var dailyStreak: Int { get { int("dailyStreak") } set { put("dailyStreak", newValue) } }
    static var streakDay: Int { get { int("streakDay") } set { put("streakDay", newValue) } }
    /// Highest Heat unlocked (see Heat).
    static var heatMax: Int { get { int("heatMax") } set { put("heatMax", newValue) } }
    /// Codex: weapons added to the drop pool with gems, and weapons ever held.
    static var unsealed: Set<String> { get { strings("unsealed") } set { put("unsealed", newValue.sorted()) } }
    static var discovered: Set<String> { get { strings("discovered") } set { put("discovered", newValue.sorted()) } }
    /// Game Center achievement ids earned (kept here too, so ones earned signed out are reported later).
    static var achievements: Set<String> { get { strings("achievements") } set { put("achievements", newValue.sorted()) } }

    // MARK: Settings (this device)

    static var selectedHero: String { get { defaults.string(forKey: "hero") ?? "warden" } set { defaults.set(newValue, forKey: "hero") } }
    static var soundOn: Bool { get { defaults.object(forKey: "sound") as? Bool ?? true } set { defaults.set(newValue, forKey: "sound") } }
    static var musicOn: Bool { get { defaults.object(forKey: "music") as? Bool ?? true } set { defaults.set(newValue, forKey: "music") } }
    /// The Heat chosen for normal runs.
    static var heat: Int { get { int("heat") } set { defaults.set(newValue, forKey: "heat") } }

    // MARK: Storage

    private static func int(_ k: String) -> Int { defaults.integer(forKey: k) }
    private static func strings(_ k: String) -> Set<String> { Set(defaults.stringArray(forKey: k) ?? []) }

    private static func put(_ k: String, _ v: Any) {
        defaults.set(v, forKey: k)
        if synced[k] != nil { cloud?.set(v, forKey: k) }
    }

    enum Merge: Equatable {
        case max, union, any
        /// The value from whichever side has the later day in `dayKey` (the larger value on a tie).
        case followsDay(String)
    }

    static let synced: [String: Merge] = [
        "gemsEarned": .max, "gemsSpent": .max, "runs": .max, "wins": .max, "gwins": .max, "kills": .max,
        "trials": .max, "best": .max, "heatMax": .max, "rankedDay": .max,
        "unlocked": .union, "unsealed": .union, "discovered": .union, "achievements": .union,
        "tutorial": .any,
        "dailyDay": .max, "dailyBest": .followsDay("dailyDay"),
        "streakDay": .max, "dailyStreak": .followsDay("streakDay"),
    ]

    /// Combines this device's progress with iCloud's.
    static func merged(local: [String: Any], cloud: [String: Any]) -> [String: Any] {
        func num(_ v: Any?) -> Int? { (v as? NSNumber)?.intValue }
        var out: [String: Any] = [:]
        for (k, rule) in synced {
            let a = local[k], b = cloud[k]
            guard a != nil || b != nil else { continue }
            switch rule {
            case .max:
                out[k] = Swift.max(num(a) ?? 0, num(b) ?? 0)
            case .union:
                out[k] = Set((a as? [String] ?? []) + (b as? [String] ?? [])).sorted()
            case .any:
                out[k] = (a as? Bool ?? false) || (b as? Bool ?? false)
            case .followsDay(let dayKey):
                let da = num(local[dayKey]) ?? 0, db = num(cloud[dayKey]) ?? 0
                out[k] = da == db ? Swift.max(num(a) ?? 0, num(b) ?? 0) : (da > db ? num(a) ?? 0 : num(b) ?? 0)
            }
        }
        return out
    }

    static func syncWithCloud() {
        guard let cloud else { return }
        var local: [String: Any] = [:], remote: [String: Any] = [:]
        for k in synced.keys {
            local[k] = defaults.object(forKey: k)
            remote[k] = cloud.object(forKey: k)
        }
        for (k, v) in merged(local: local, cloud: remote) {
            defaults.set(v, forKey: k)
            cloud.set(v, forKey: k)
        }
    }

    /// Before iCloud sync, gems were a single number.
    static func migrateLegacyGems() {
        guard defaults.object(forKey: "gemsEarned") == nil, defaults.object(forKey: "gems") != nil else { return }
        put("gemsEarned", defaults.integer(forKey: "gems"))
        put("gemsSpent", 0)
        defaults.removeObject(forKey: "gems")
    }

    /// At launch: upgrade old saves, pull progress from iCloud and keep listening for it.
    static func start() {
        migrateLegacyGems()
        guard let cloud else { return }
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
                                               object: cloud, queue: .main) { _ in
            MainActor.assumeIsolated {
                syncWithCloud()
                NotificationCenter.default.post(name: changed, object: nil)
            }
        }
        cloud.synchronize()
        syncWithCloud()
    }
}
