import Foundation

struct RunResult {
    let victory: Bool
    let gems: Int
    let score: Int
    let achievements: [Achievement]
}

enum RunRecord {
    /// Banks a finished run, once, the moment it ends: clears the checkpoint (so quitting the app can't
    /// undo it), pays the gems, updates stats and posts the score.
    static func finish(_ s: RunState, victory: Bool) -> RunResult {
        RunSave.clear()
        let posts = s.countsOnLeaderboard   // before Save.runs changes (rookie runs don't post)
        let gems = s.gems(victory: victory)
        let score = s.score(victory: victory)
        Save.gemsEarned += gems
        Save.runs += 1
        Save.lastRun = victory ? "won" : "\(s.floorName) \(s.biomeName)"
        Save.totalKills += s.kills
        Save.totalTrials += s.trialsDone
        Save.bestDepth = max(Save.bestDepth, s.depth + (victory ? 1 : 0))
        if victory {
            if s.mode == .genesis { Save.genesisVictories += 1 } else { Save.victories += 1 }
            Heat.recordWin(s)
        }
        if let day = s.daily {
            if s.ranked {
                // a run finished after midnight UTC was a different dungeon from the board now showing
                if day == Daily.today { GameCenter.submit(score, to: [GameCenter.daily]) }
                Daily.recordRanked(day: day, score: score)
            }
        } else if posts {
            GameCenter.submit(score, to: [s.mode == .genesis ? GameCenter.genesis : GameCenter.adventure])
        }
        let new = Achievement.check(run: s, victory: victory)
        return RunResult(victory: victory, gems: gems, score: score, achievements: new)
    }
}
