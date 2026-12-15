import Foundation

/// Saved data. Progress (gems, unlocks, stats, codex, achievements, daily record) is mirrored to iCloud
/// key-value storage, so it follows the player to a new device; settings stay on each device.
///
/// Devices merge without losing or duplicating progress: counts (gems earned, runs, kills...) are kept
/// per device and added up, records take the larger value, sets are combined, and the daily record
/// follows the later day. Gems spent are never stored: they're worked out from what's owned (heroes
/// and unsealed weapons), so two devices buying different things offline both pay for them.
enum Save {
    static var defaults = UserDefaults.standard
    /// iCloud key-value storage; nil turns syncing off (unit tests).
    static var cloud: NSUbiquitousKeyValueStore? = .default
    /// Posted when progress arrives from another device, so an open menu can redraw.
    static let changed = Notification.Name("SaveChanged")

    // MARK: Progress (synced)

    /// What the player can spend: everything earned minus the price of everything owned.
    static var gems: Int { gemsEarned - gemsSpent }
    static var gemsEarned: Int { get { counter("gemsBy") } set { setCounter("gemsBy", newValue) } }
    /// What everything owned cost when it was bought (`paid`), so a later price change neither refunds
    /// nor charges anyone. Things bought before prices were recorded count at today's price.
    static var gemsSpent: Int {
        let p = paid
        return HeroDef.all.filter { unlocked.contains($0.id) }.reduce(0) { $0 + (p["hero." + $1.id] ?? $1.cost) }
            + Weapons.all.filter { unsealed.contains($0.id) }.reduce(0) { $0 + (p["weapon." + $1.id] ?? Codex.price($1)) }
    }
    /// Price paid per purchase ("hero.<id>", "weapon.<id>").
    static var paid: [String: Int] {
        get { (defaults.dictionary(forKey: "paid") ?? [:]).compactMapValues { ($0 as? NSNumber)?.intValue } }
        set { put("paid", newValue) }
    }
    static func recordPurchase(_ key: String, price: Int) {
        var p = paid
        p[key] = price
        paid = p
    }
    static var unlocked: Set<String> {
        get { Set(defaults.stringArray(forKey: "unlocked") ?? ["warden", "ranger"]) }
        set { put("unlocked", newValue.sorted()) }
    }
    static var runs: Int { get { counter("runsBy") } set { setCounter("runsBy", newValue) } }
    static var victories: Int { get { counter("winsBy") } set { setCounter("winsBy", newValue) } }
    static var genesisVictories: Int { get { counter("gwinsBy") } set { setCounter("gwinsBy", newValue) } }
    static var totalKills: Int { get { counter("killsBy") } set { setCounter("killsBy", newValue) } }
    static var totalTrials: Int { get { counter("trialsBy") } set { setCounter("trialsBy", newValue) } }
    /// Breaches sealed (the Mentor and Merchant remark on it).
    static var breachesSealed: Int { get { counter("breachesBy") } set { setCounter("breachesBy", newValue) } }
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
    /// How this device's last run ended: "won", or the floor and realm it fell on ("2-3 Frost Hollow").
    static var lastRun: String { get { defaults.string(forKey: "lastRun") ?? "" } set { defaults.set(newValue, forKey: "lastRun") } }

    // MARK: Storage

    private static func int(_ k: String) -> Int { defaults.integer(forKey: k) }

    /// This install's id in the per-device counts (never synced).
    static var deviceID: String {
        if let id = defaults.string(forKey: "deviceID") { return id }
        let id = UUID().uuidString
        defaults.set(id, forKey: "deviceID")
        return id
    }

    private static func counts(_ k: String) -> [String: Int] {
        (defaults.dictionary(forKey: k) ?? [:]).compactMapValues { ($0 as? NSNumber)?.intValue }
    }

    /// A count kept per device: the total is the sum, and each device only ever changes its own entry.
    private static func counter(_ k: String) -> Int { counts(k).values.reduce(0, +) }

    private static func setCounter(_ k: String, _ total: Int) {
        var c = counts(k)
        c[deviceID, default: 0] += total - counter(k)
        put(k, c)
    }
    private static func strings(_ k: String) -> Set<String> { Set(defaults.stringArray(forKey: k) ?? []) }

    private static func put(_ k: String, _ v: Any) {
        defaults.set(v, forKey: k)
        if synced[k] != nil { cloud?.set(v, forKey: k) }
    }

    enum Merge: Equatable {
        /// perDevice: [key: number] dictionaries (per-device counts, prices paid), combined entry by entry
        /// keeping the larger value.
        case max, union, any, perDevice
        /// The value from whichever side has the later day in `dayKey` (the larger value on a tie).
        case followsDay(String)
    }

    static let synced: [String: Merge] = [
        "gemsBy": .perDevice, "runsBy": .perDevice, "winsBy": .perDevice, "gwinsBy": .perDevice,
        "killsBy": .perDevice, "trialsBy": .perDevice, "paid": .perDevice, "breachesBy": .perDevice,
        "best": .max, "heatMax": .max, "rankedDay": .max,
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
            case .perDevice:
                let da = (a as? [String: Any] ?? [:]).compactMapValues(num), db = (b as? [String: Any] ?? [:]).compactMapValues(num)
                out[k] = da.merging(db) { Swift.max($0, $1) }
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

    /// Older saves kept each count as one number ("runs"), and gems as one balance ("gems") or as
    /// earned and spent totals. They move into a shared "legacy" entry of the per-device counts. Every
    /// device migrating holds the same already-merged numbers, so legacy entries combine by max, not sum.
    static func migrateLegacyCounts() {
        func old(_ k: String) -> Int? {
            let a = (defaults.object(forKey: k) as? NSNumber)?.intValue, b = (cloud?.object(forKey: k) as? NSNumber)?.intValue
            return a == nil && b == nil ? nil : Swift.max(a ?? 0, b ?? 0)
        }
        for (oldKey, newKey) in [("runs", "runsBy"), ("wins", "winsBy"), ("gwins", "gwinsBy"), ("kills", "killsBy"), ("trials", "trialsBy")]
        where defaults.object(forKey: newKey) == nil {
            if let v = old(oldKey) { put(newKey, ["legacy": v]) }
        }
        guard defaults.object(forKey: "gemsBy") == nil else { return }
        // keep the balance the player had: what they had left plus what they own is now worth
        let balance: Int?
        if let earned = old("gemsEarned") { balance = earned - (old("gemsSpent") ?? 0) }
        else { balance = (defaults.object(forKey: "gems") as? NSNumber)?.intValue }
        if let balance { put("gemsBy", ["legacy": balance + gemsSpent]) }
        defaults.removeObject(forKey: "gems")
    }

    /// At launch: upgrade old saves, pull progress from iCloud and keep listening for it.
    static func start() {
        migrateLegacyCounts()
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
