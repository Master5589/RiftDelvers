import Foundation

/// What the Mentor and the Merchant say when you walk in: a line that reacts to how your runs have gone
/// (your last death, wins, breaches sealed, Heat), so coming back after a loss has something new in it.
enum Voices {
    private static var deaths: Int { max(0, Save.runs - Save.victories - Save.genesisVictories) }
    private static var lastFall: String? { Save.lastRun.isEmpty || Save.lastRun == "won" ? nil : Save.lastRun }

    static func merchant(_ s: RunState) -> String {
        var lines: [String] = []
        if let fall = lastFall { lines.append("Back from \(fall)? Buy better.") }
        if Save.lastRun == "won" { lines.append("A rift-closer! Prices stay the same.") }
        if Save.breachesSealed >= 25 { lines.append("\(Save.breachesSealed) breaches! The rift haggles with you.") }
        else if Save.breachesSealed >= 5 { lines.append("\(Save.breachesSealed) breaches sealed? Rift shards sell well.") }
        if s.heat > 0 { lines.append("Heat \(s.heat)? You'll want the good stuff.") }
        if deaths >= 10 { lines.append("Again? I kept your usual aside.") }
        if s.daily != nil { lines.append("Same stock for everyone today.") }
        return "Merchant: \"\(lines.randomElement() ?? "Fine wares, fair prices!")\""
    }

    static func mentor(_ s: RunState) -> String {
        var lines: [String] = []
        if let fall = lastFall { lines.append("You fell at \(fall). Train harder.") }
        if Save.genesisVictories > 0 { lines.append("You closed the true rift. Again.") }
        if Save.breachesSealed >= 5 { lines.append("\(Save.breachesSealed) breaches. The rift knows you now.") }
        if Save.totalTrials >= 10 { lines.append("\(Save.totalTrials) trials. Nearly worth teaching.") }
        return "Mentor: \"\(lines.randomElement() ?? "Gold for growth, delver.")\""
    }
}
