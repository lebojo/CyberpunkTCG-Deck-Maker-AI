import Foundation

extension Report {
    static func gauntletAverage(_ duels: [DuelStats]) -> (score: Double, margin: Double) {
        let games = duels.reduce(0) { $0 + $1.games }
        guard games > 0 else { return (0, 0) }
        let score = duels.reduce(0.0) { $0 + $1.scoreA * Double($1.games) } / Double(games)
        return (score, 1.96 * (score * (1 - score) / Double(games)).squareRoot())
    }

    public static func gauntlet(decks: [DeckList], duels: [DuelStats]) -> String {
        var lines: [String] = []
        lines.append("Gauntlet : \(decks[0].name) contre \(duels.count) decks")
        lines.append("")
        for (offset, stats) in duels.enumerated() {
            lines.append("  vs \(pad(decks[offset + 1].name, 34)) \(percent(stats.scoreA))  ±\(percent(stats.confidenceMargin))  (\(stats.games) parties)")
        }
        let average = gauntletAverage(duels)
        lines.append("")
        lines.append("  win rate global : \(percent(average.score))  ±\(percent(average.margin))")
        return lines.joined(separator: "\n")
    }

    public static func gauntletMarkdown(decks: [DeckList], duels: [DuelStats]) -> String {
        var lines: [String] = []
        lines.append("# Gauntlet : \(markdownCell(decks[0].name))")
        lines.append("")
        lines.append("| Adversaire | Win rate | Marge | Parties |")
        lines.append("|---|---|---|---|")
        for (offset, stats) in duels.enumerated() {
            lines.append("| \(markdownCell(decks[offset + 1].name)) | **\(percent(stats.scoreA))** | ±\(percent(stats.confidenceMargin)) | \(stats.games) |")
        }
        let average = gauntletAverage(duels)
        lines.append("| **Global** | **\(percent(average.score))** | ±\(percent(average.margin)) | \(duels.reduce(0) { $0 + $1.games }) |")
        return lines.joined(separator: "\n") + "\n"
    }
}
