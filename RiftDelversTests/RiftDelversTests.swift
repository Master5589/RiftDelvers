import Foundation
import Testing
@testable import RiftDelvers

/// Save, run and daily logic. Every test starts from empty saved data in its own UserDefaults suite,
/// with iCloud sync off, so it never touches the player's real progress.
@Suite(.serialized)
struct RiftDelversTests {
    init() {
        let suite = "RiftDelversTests"
        UserDefaults().removePersistentDomain(forName: suite)
        Save.defaults = UserDefaults(suiteName: suite)!
        Save.cloud = nil
    }

    private func newRun(heat: Int = 0) -> RunState {
        let s = RunState(mode: .adventure, hero: HeroDef.get("warden"))
        s.heat = heat
        return s
    }

    // MARK: - Run saves

    @Test func endingARunClearsItsCheckpointAndPaysGems() {
        let s = newRun()
        s.kills = 12
        s.floorsCleared = 2
        RunSave.store(s)
        #expect(RunSave.load() != nil)

        let result = RunRecord.finish(s, victory: false)

        #expect(RunSave.load() == nil)   // force-quitting after dying can't bring the run back
        #expect(result.gems == s.gems(victory: false))
        #expect(Save.gems == result.gems)
        #expect(Save.runs == 1)
        #expect(Save.totalKills == 12)
    }

    @Test func checkpointKeepsDailySeedAndHeat() throws {
        let s = Daily.newRun(day: 20261211)
        s.stage = 1; s.floor = 3; s.hp = 5; s.gold = 40
        RunSave.store(s)

        let loaded = try #require(RunSave.load())
        #expect(loaded.daily == 20261211)
        #expect(loaded.ranked)
        #expect(loaded.seed == 20261211)
        #expect(loaded.stage == 1 && loaded.floor == 3)
        #expect(loaded.hp == 5 && loaded.gold == 40)
        #expect(loaded.biomePlan == s.biomePlan)

        let hot = newRun(heat: 3)
        RunSave.store(hot)
        #expect(RunSave.load()?.heat == 3)
    }

    @Test func resumingNeverGivesBackLostHP() throws {
        let s = newRun()
        s.hp = 7
        RunSave.store(s)

        RunSave.lowerHP(to: 3)
        #expect(try #require(RunSave.load()).hp == 3)
        RunSave.lowerHP(to: 6)                       // healing later on the floor doesn't raise it
        #expect(try #require(RunSave.load()).hp == 3)
        RunSave.lowerHP(to: 0)                       // a checkpoint is never dead on arrival
        #expect(try #require(RunSave.load()).hp == 1)
    }

    @Test func checkpointsFromBeforeSeedsAndHeatStillLoad() throws {
        let s = Daily.newRun(day: 20261209)
        RunSave.store(s)
        // strip the fields this update added, as an older save would lack them
        let data = try #require(Save.defaults.data(forKey: "run"))
        var json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        for k in ["ranked", "seed", "heat"] { json[k] = nil }
        Save.defaults.set(try JSONSerialization.data(withJSONObject: json), forKey: "run")

        let loaded = try #require(RunSave.load())
        #expect(loaded.daily == 20261209)
        #expect(loaded.seed == 20261209)   // the old daily dungeon carries on
        #expect(loaded.heat == 0)
    }

    // MARK: - Seeds and the daily run

    @Test func seededRunsRepeatExactly() {
        let a = Daily.seededRun(seed: 123_456, hero: HeroDef.get("warden"))
        let b = Daily.seededRun(seed: 123_456, hero: HeroDef.get("warden"))
        #expect(a.biomePlan == b.biomePlan)
        var ga = a.rng(5, 3, 1), gb = b.rng(5, 3, 1), other = a.rng(5, 3, 2)
        let xs = (0..<4).map { _ in ga.next() }
        #expect(xs == (0..<4).map { _ in gb.next() })
        #expect(xs != (0..<4).map { _ in other.next() })
    }

    @Test func dailySeedIsTheDate() {
        #expect(Daily.newRun(day: 20261211).seed == 20261211)
    }

    @Test func seedCodesRoundTrip() {
        for seed: UInt64 in [0, 1, 31, 32, 20261211, SeedCode.count - 1] {
            let code = SeedCode.string(seed)
            #expect(code.count == 6)
            #expect(SeedCode.parse(code) == seed)
        }
        #expect(SeedCode.parse("k7q2mx") == SeedCode.parse("K7Q2MX"))   // case doesn't matter
        #expect(SeedCode.parse("O0IL11") == SeedCode.parse("001111"))   // look-alike letters read as digits
        #expect(SeedCode.parse("ABC") == nil)
        #expect(SeedCode.parse("ABCDEU") == nil)
    }

    @Test func onlyTheFirstDailyRunOfTheDayIsRanked() {
        let ranked = Daily.newRun(day: 20261210)
        let practice = Daily.newRun(day: 20261210)
        #expect(ranked.ranked)
        #expect(!practice.ranked)

        practice.floorsCleared = 9
        _ = RunRecord.finish(practice, victory: false)
        #expect(Save.dailyBest == 0)               // practice never counts

        ranked.floorsCleared = 2
        let r = RunRecord.finish(ranked, victory: false)
        #expect(Save.dailyDay == 20261210)
        #expect(Save.dailyBest == r.score)
        #expect(Save.dailyStreak == 1)
    }

    @Test func dailyStreakCountsDaysInARow() {
        Daily.recordRanked(day: 20261130, score: 10)
        Daily.recordRanked(day: 20261201, score: 20)   // across a month boundary
        #expect(Save.dailyStreak == 2)
        Daily.recordRanked(day: 20261201, score: 30)   // same day again doesn't add
        #expect(Save.dailyStreak == 2)
        Daily.recordRanked(day: 20261203, score: 40)   // a missed day restarts it
        #expect(Save.dailyStreak == 1)
        #expect(Daily.dayBefore(20270101) == 20261231)
    }

    @Test func shareTextShowsOneSquarePerFloor() {
        let s = Daily.seededRun(seed: SeedCode.parse("K7Q2MX")!, hero: HeroDef.get("warden"))
        s.floorsCleared = 7
        let text = Daily.shareText(s, victory: false, score: 1234)
        #expect(text.contains("🟩🟩🟩🟩👑 🟩🟩💀"))
        #expect(text.contains("Seed K7Q2MX"))
        #expect(text.contains("score 1234"))
    }

    // MARK: - Heat

    @Test func heatMultipliesScoreAndGems() {
        let cold = newRun(), hot = newRun(heat: 2)
        for s in [cold, hot] { s.floorsCleared = 3; s.kills = 40 }
        #expect(cold.score(victory: false) == 700)
        #expect(hot.score(victory: false) == 980)
        #expect(hot.gems(victory: false) == Int((Double(cold.gems(victory: false)) * 1.4).rounded()))
    }

    @Test func winningUnlocksTheNextHeat() {
        _ = RunRecord.finish(newRun(), victory: true)
        #expect(Save.heatMax == 1)
        _ = RunRecord.finish(newRun(heat: 1), victory: true)
        #expect(Save.heatMax == 2)
        _ = RunRecord.finish(newRun(heat: 1), victory: false)
        #expect(Save.heatMax == 2)
        let seeded = Daily.seededRun(seed: 5, hero: HeroDef.get("warden"))
        seeded.heat = 4
        _ = RunRecord.finish(seeded, victory: true)   // seed runs don't unlock Heat
        #expect(Save.heatMax == 2)
    }

    // MARK: - Codex

    @Test func sealedWeaponsNeverDropOnNormalRuns() {
        let s = newRun()
        let sealed = s.sealedWeapons
        #expect(!sealed.isEmpty)
        #expect(sealed == Set(Weapons.all.filter { $0.rarity >= 4 }.map(\.id)))
        var g = SystemRandomNumberGenerator()
        for _ in 0..<500 {
            #expect(!sealed.contains(Weapons.random(depth: 40, minRarity: 2, excluding: sealed, using: &g).id))
        }
        // seeded runs keep the full pool, so everyone on the same seed finds the same loot
        #expect(Daily.seededRun(seed: 9, hero: HeroDef.get("warden")).sealedWeapons.isEmpty)
    }

    @Test func unsealingCostsGemsAndAddsToThePool() throws {
        let w = try #require(Weapons.all.first { $0.rarity == 4 })
        #expect(!Codex.unseal(w))                  // can't afford it
        Save.gems = Codex.price(w)
        #expect(Codex.unseal(w))
        #expect(Save.gems == 0)
        #expect(!Codex.sealed.contains(w.id))
        #expect(!Codex.unseal(w))                  // already unsealed
    }

    // MARK: - Saved progress and iCloud merging

    @Test func gemsAreEarnedMinusSpent() {
        Save.gems += 50
        Save.gems -= 20
        #expect(Save.gemsEarned == 50)
        #expect(Save.gemsSpent == 20)
        #expect(Save.gems == 30)
    }

    @Test func oldGemCountMigrates() {
        Save.defaults.set(77, forKey: "gems")
        Save.migrateLegacyGems()
        #expect(Save.gems == 77)
        #expect(Save.defaults.object(forKey: "gems") == nil)
        Save.migrateLegacyGems()                   // only once
        #expect(Save.gems == 77)
    }

    @Test func devicesMergeWithoutLosingProgress() {
        let m = Save.merged(
            local: ["gemsEarned": 300, "runs": 4, "unlocked": ["warden", "ranger"], "tutorial": false,
                    "dailyDay": 20261210, "dailyBest": 900],
            cloud: ["gemsEarned": 250, "runs": 9, "unlocked": ["warden", "pyro"], "tutorial": true,
                    "dailyDay": 20261211, "dailyBest": 400])
        #expect(m["gemsEarned"] as? Int == 300)
        #expect(m["runs"] as? Int == 9)
        #expect(m["unlocked"] as? [String] == ["pyro", "ranger", "warden"])
        #expect(m["tutorial"] as? Bool == true)
        #expect(m["dailyDay"] as? Int == 20261211)
        #expect(m["dailyBest"] as? Int == 400)    // the later day's score, even though it is lower
    }

    // MARK: - Achievements

    @Test func achievementsAreEarnedOnce() {
        Save.totalKills = 1000
        #expect(Achievement.check().contains(.slayer1000))
        #expect(Achievement.check().isEmpty)
        #expect(Save.achievements.contains(Achievement.slayer1000.id))
    }
}
