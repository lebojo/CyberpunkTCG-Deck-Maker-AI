import Foundation

public extension Report {
    static func policyLabel(_ policy: Policy) -> String {
        guard policy.search else { return policy.config.legacy ? "gloutonne (ancienne)" : "gloutonne" }
        var label = policy.config.mcts ? "mcts \(policy.config.iterations) it" : "recherche"
        if policy.config.legacy { label += " (ancienne)" }
        if policy.config.blockLookahead { label += " + blocages anticipés" }
        if policy.config.bluff { label += " + bluff" }
        return label
    }

    struct SeatSwapSummary {
        public let score: Double
        public let margin: Double
        public let games: Int
        public let combatFirst: CombatTotals
        public let combatSecond: CombatTotals
    }

    static func seatSwapSummary(straight: DuelStats, swapped: DuelStats) -> SeatSwapSummary {
        let games = straight.games + swapped.games
        let points = straight.scoreA * Double(straight.games) + swapped.scoreA * Double(swapped.games)
        let score = games == 0 ? 0 : points / Double(games)
        let margin = games == 0 ? 0 : 1.96 * (score * (1 - score) / Double(games)).squareRoot()
        var first = straight.combatA
        first.merge(swapped.combatA)
        var second = straight.combatB
        second.merge(swapped.combatB)
        return SeatSwapSummary(score: score, margin: margin, games: games, combatFirst: first, combatSecond: second)
    }

    static func seatSwap(a: DeckList, b: DeckList, labels: [String], straight: DuelStats, swapped: DuelStats) -> String {
        let summary = seatSwapSummary(straight: straight, swapped: swapped)
        var lines: [String] = []
        lines.append("IA 1 : \(labels[0])   contre   IA 2 : \(labels[1])   (decks échangés, \(summary.games) parties)")
        lines.append("")
        lines.append("  IA 1 avec \(pad(a.name, 34)) contre \(b.name) : \(percent(straight.scoreA))  ±\(percent(straight.confidenceMargin))")
        lines.append("  IA 1 avec \(pad(b.name, 34)) contre \(a.name) : \(percent(swapped.scoreA))  ±\(percent(swapped.confidenceMargin))")
        lines.append("  IA 1 au total : \(percent(summary.score))  ±\(percent(summary.margin))")
        lines.append("  combats par partie : " + combat("IA 1", summary.combatFirst, games: summary.games) + " ; " + combat("IA 2", summary.combatSecond, games: summary.games))
        return lines.joined(separator: "\n")
    }

    static func seatSwapMarkdown(a: DeckList, b: DeckList, labels: [String], straight: DuelStats, swapped: DuelStats) -> String {
        let summary = seatSwapSummary(straight: straight, swapped: swapped)
        var lines: [String] = []
        lines.append("| IA 1 (\(labels[0])) avec | contre (IA 2 : \(labels[1])) | WR IA 1 | ± |")
        lines.append("|---|---|---|---|")
        lines.append("| \(a.name) | \(b.name) | \(percent(straight.scoreA)) | \(percent(straight.confidenceMargin)) |")
        lines.append("| \(b.name) | \(a.name) | \(percent(swapped.scoreA)) | \(percent(swapped.confidenceMargin)) |")
        lines.append("| **total** | | **\(percent(summary.score))** | \(percent(summary.margin)) |")
        return lines.joined(separator: "\n") + "\n"
    }
}
