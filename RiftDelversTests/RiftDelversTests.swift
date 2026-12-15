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

    @Test func seededFloorsRollTheSameBossChestsAndDrops() {
        func rolls(_ seed: UInt64) -> [String] {
            let s = Daily.seededRun(seed: seed, hero: HeroDef.get("warden"))
            var out: [String] = []
            for (stage, floor) in [(0, 1), (0, 5), (1, 5), (2, 3)] {
                s.stage = stage; s.floor = floor
                out.append(s.boss.id)
                for room in 0..<36 {
                    out.append("\(s.rewardChest(room: room)) \(s.rewardChestDrops(room: room))")
                    var wave = s.rng(5, room, 1)
                    out.append("\(s.enemyDrops(roll: wave.next(), elite: room % 5 == 0))")
                }
                for tile in stride(from: 0, to: 2000, by: 37) { out.append(String(describing: s.crateDrop(tile: tile))) }
            }
            return out
        }
        #expect(rolls(424_242) == rolls(424_242))
        #expect(rolls(424_242) != rolls(424_243))
    }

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

    @Test func theDailyIsRankedFirstThenPractice() {
        let ranked = Daily.newRun(day: 20261210)
        let practice = Daily.newRun(day: 20261210)
        #expect(ranked.ranked)                     // the first run of the day, played blind
        #expect(!practice.ranked)                  // after it, practice
        for s in [ranked, practice] { s.kills = 40; s.floorsCleared = 6 }
        #expect(ranked.gems(victory: false) > 0)
        #expect(practice.gems(victory: false) == 0)   // practice can't be farmed for gems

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

    @Test func dailyRulesDontRepeatWithinACycle() {
        // nine-day cycles counted from 1970: Jan 4 2026 is day 20457, a multiple of 9, so it starts one
        let cycle = (4...12).map { DailyRule.forDay(20260100 + $0) }
        #expect(Set(cycle) == Set(DailyRule.allCases))   // every rule once, plain day included
        for day in [20261210, 20261211, 20270101] {
            #expect(DailyRule.forDay(day) == DailyRule.forDay(day))
            #expect(Daily.newRun(day: day).dailyRule == DailyRule.forDay(day))
        }
        #expect(newRun().dailyRule == .none)
    }

    @Test func rookieRunsPayGemsButDontPostScores() {
        let s = newRun()
        #expect(s.isRookie && !s.countsOnLeaderboard)
        s.kills = 40
        #expect(s.gems(victory: false) > 0)
        for _ in 0..<3 { _ = RunRecord.finish(newRun(), victory: false) }
        #expect(!newRun().isRookie && newRun().countsOnLeaderboard)   // from the fourth run on
    }

    @Test func pricesPaidStayPaidWhenPricesChange() throws {
        Save.gemsEarned = 500
        let w = try #require(Weapons.all.first { $0.rarity == 4 })
        #expect(Codex.unseal(w))
        Save.paid = ["weapon." + w.id: 999]          // as if the price had since changed
        #expect(Save.gemsSpent == 999)
        Save.paid = [:]                              // bought before prices were recorded: today's price
        #expect(Save.gemsSpent == Codex.price(w))
    }

    @Test func seedRunsPayNoGems() {
        let seeded = Daily.seededRun(seed: 77, hero: HeroDef.get("warden"))
        let daily = Daily.newRun(day: 20261212)
        for s in [seeded, daily] { s.kills = 40; s.floorsCleared = 6; s.bossesKilled = 1 }
        #expect(seeded.gems(victory: true) == 0)
        #expect(daily.gems(victory: true) > 0)
        _ = RunRecord.finish(seeded, victory: true)
        #expect(Save.gems == 0)
    }

    // MARK: - Blessings

    @Test func combosNeedTwoFromEachSchool() {
        var g = SeededRNG(seed: 1)
        for _ in 0..<200 {
            #expect(Buffs.choices(3, excluding: [], using: &g).allSatisfy { !$0.isCombo })
            #expect(Buffs.choices(3, excluding: [.burnRounds, .frostRounds], using: &g).allSatisfy { !$0.isCombo })   // one each isn't enough
        }
        let built: [BuffID] = [.burnRounds, .kindling, .frostRounds, .shatter]   // two Fire, two Frost
        #expect(Buffs.combosOpen(built).map(\.id) == [.thermalShock])
        let offer = Buffs.choices(3, excluding: built, using: &g)
        #expect(offer.count == 3)
        #expect(offer.contains { $0.id == .thermalShock })   // an open combo is always on offer
        #expect(Set(offer.map(\.id)).count == 3)
        #expect(Buffs.combosOpen(built + [.thermalShock]).isEmpty)
        // every pair of schools has exactly one combo
        let pairs = Buffs.all.compactMap { b in b.comboWith.map { Set([b.school, $0]) } }
        #expect(pairs.count == 10 && Set(pairs).count == 10)
    }

    @Test func theBlessingScreenSaysWhatTheNextComboNeeds() {
        #expect(Buffs.comboHint([]) == nil)
        let hint = Buffs.comboHint([.burnRounds, .kindling, .frostRounds])
        #expect(hint?.contains("1 more") == true && hint?.hasSuffix("blessing") == true)
        #expect(Buffs.opens(Buffs.get(.shatter), owned: [.burnRounds, .kindling, .frostRounds])?.id == .thermalShock)
        #expect(Buffs.opens(Buffs.get(.swiftness), owned: [.burnRounds, .kindling, .frostRounds]) == nil)
    }

    @Test func blessingsComeEveryOtherFloor() {
        let s = newRun()
        let offers = (1...5).map { f -> Bool in s.floor = f; return s.offersBlessingOnArrival }
        #expect(offers == [true, false, true, false, false])   // floor 5's comes after the boss
        #expect(Set(Buffs.all.filter { !$0.isCombo }.map(\.school)) == Set(School.allCases))
        for school in School.allCases {
            #expect(Buffs.all.filter { !$0.isCombo && $0.school == school }.count == 6)
        }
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
        Save.gemsEarned = Codex.price(w)
        #expect(Codex.unseal(w))
        #expect(Save.gems == 0)
        #expect(!Codex.sealed.contains(w.id))
        #expect(!Codex.unseal(w))                  // already unsealed
    }

    // MARK: - Saved progress and iCloud merging

    @Test func gemsSpentIsWhatTheOwnedThingsCost() throws {
        Save.gemsEarned = 300
        Save.unlocked = Save.unlocked.union(["pyro"])                       // 60
        let w = try #require(Weapons.all.first { $0.rarity == 4 })
        #expect(Codex.unseal(w))                                            // 60
        #expect(Save.gemsSpent == 120)
        #expect(Save.gems == 180)
    }

    @Test func oldSavesMigrateKeepingTheBalance() {
        Save.defaults.set(77, forKey: "gems")
        Save.defaults.set(12, forKey: "runs")
        Save.migrateLegacyCounts()
        #expect(Save.gems == 77)
        #expect(Save.runs == 12)
        #expect(Save.defaults.object(forKey: "gems") == nil)
        Save.migrateLegacyCounts()                 // only once
        #expect(Save.gems == 77 && Save.runs == 12)
    }

    @Test func earnedAndSpentTotalsMigrate() {
        // the previous version: earned and spent totals, with Pyromancer bought
        Save.defaults.set(500, forKey: "gemsEarned")
        Save.defaults.set(60, forKey: "gemsSpent")
        Save.unlocked = Save.unlocked.union(["pyro"])
        Save.migrateLegacyCounts()
        #expect(Save.gems == 440)
    }

    @Test func twoDevicesPlayingOfflineBothKeepEverything() {
        // each earned gems and bought a different hero offline; both already held the same migrated 100
        let m = Save.merged(
            local: ["gemsBy": ["phone": 300, "legacy": 100], "runsBy": ["phone": 4], "unlocked": ["warden", "ranger", "pyro"],
                    "tutorial": false, "dailyDay": 20261210, "dailyBest": 900],
            cloud: ["gemsBy": ["ipad": 250, "legacy": 100], "runsBy": ["ipad": 9, "phone": 2], "unlocked": ["warden", "ranger", "tinker"],
                    "tutorial": true, "dailyDay": 20261211, "dailyBest": 400])
        for (k, v) in m { Save.defaults.set(v, forKey: k) }
        #expect(Save.gemsEarned == 650)            // nothing earned on either device is lost
        #expect(Save.gemsSpent == 180)             // both heroes are paid for: 60 + 120
        #expect(Save.gems == 470)
        #expect(Save.runs == 13)                   // the phone's newer count (4) wins over iCloud's older 2
        #expect(m["unlocked"] as? [String] == ["pyro", "ranger", "tinker", "warden"])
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
