import Foundation

public enum CardUsageReport {
    public struct Row: Sendable {
        public let cardId: Int
        public let name: String
        public let copies: Int
        public let line: CardLine
        public let delta: Double?
    }

    static func rate(_ value: Double?) -> String {
        value.map { Report.percent($0) } ?? "-"
    }

    static func points(_ value: Double?) -> String {
        value.map { String(format: "%+.1f", $0 * 100) } ?? "-"
    }

    static func share(_ part: Int, _ whole: Int) -> String {
        whole == 0 ? "-" : Report.percent(Double(part) / Double(whole))
    }

    static func difference(_ with: Double?, _ without: Double?) -> Double? {
        guard let with, let without else { return nil }
        return with - without
    }

    public static func mainRows(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> [Row] {
        var copies: [Int: Int] = [:]
        for id in deck.main { copies[id, default: 0] += 1 }
        return copies.map { id, count in
            let line = stats.line(id)
            return Row(cardId: id, name: catalog.data[id].name, copies: count, line: line, delta: difference(line.seen.winRate, stats.withoutRate(line.seen)))
        }
        .sorted { ($0.delta ?? -.infinity, $1.name) > ($1.delta ?? -.infinity, $0.name) }
    }

    public static func legendRows(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> [Row] {
        Array(Set(deck.legends)).map { id in
            let line = stats.line(id)
            return Row(cardId: id, name: catalog.data[id].name, copies: 1, line: line, delta: difference(line.called.winRate, stats.withoutRate(line.called)))
        }
        .sorted { ($0.delta ?? -.infinity, $1.name) > ($1.delta ?? -.infinity, $0.name) }
    }

    public static func text(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> String {
        let pad = Report.pad
        func right(_ text: String, _ width: Int) -> String {
            text.count >= width ? text : String(repeating: " ", count: width - text.count) + text
        }
        var lines: [String] = []
        lines.append("Cartes de \(deck.name) : \(stats.all.games) parties, win rate \(rate(stats.all.winRate))")
        lines.append("  Écart = WR quand la carte est piochée − WR quand elle ne l'est pas (en points). Jouée / Vendue : part des parties où la carte piochée a été jouée / vendue (au moins un exemplaire, une carte jouée n'est pas comptée vendue). Bloquée = piochée mais ni jouée ni vendue.")
        lines.append("")
        lines.append("  " + pad("Carte", 32) + right("Ex.", 4) + right("Piochée", 9) + right("WR pioch.", 10) + right("WR sans", 9) + right("Écart", 7) + right("Jouée", 8) + right("WR jouée", 10) + right("Vendue", 8) + right("Bloquée", 9) + right("WR bloq.", 10))
        for row in mainRows(deck: deck, stats: stats, catalog: catalog) {
            let line = row.line
            lines.append("  " + pad(String(row.name.prefix(31)), 32)
                + right("\(row.copies)", 4)
                + right(share(line.seen.games, stats.all.games), 9)
                + right(rate(line.seen.winRate), 10)
                + right(rate(stats.withoutRate(line.seen)), 9)
                + right(points(row.delta), 7)
                + right(share(line.played.games, line.seen.games), 8)
                + right(rate(line.played.winRate), 10)
                + right(share(line.sold.games, line.seen.games), 8)
                + right(share(line.stuck.games, line.seen.games), 9)
                + right(rate(line.stuck.winRate), 10))
        }
        lines.append("")
        lines.append("  " + pad("Légende", 32) + right("Appelée", 12) + right("Tour moyen", 12) + right("WR appelée", 12) + right("WR sans", 9) + right("Écart", 7))
        for row in legendRows(deck: deck, stats: stats, catalog: catalog) {
            let line = row.line
            lines.append("  " + pad(String(row.name.prefix(31)), 32)
                + right(share(line.called.games, stats.all.games), 12)
                + right(line.averageCallTurn.map { String(format: "%.1f", $0) } ?? "-", 12)
                + right(rate(line.called.winRate), 12)
                + right(rate(stats.withoutRate(line.called)), 9)
                + right(points(row.delta), 7))
        }
        return lines.joined(separator: "\n")
    }

    public static func markdown(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> String {
        let cell = Report.markdownCell
        var lines: [String] = []
        lines.append("## Cartes de \(cell(deck.name))")
        lines.append("")
        lines.append("\(stats.all.games) parties, win rate \(rate(stats.all.winRate)). Écart = WR quand la carte est piochée − WR quand elle ne l'est pas (en points). Jouée / Vendue : part des parties où la carte piochée a été jouée / vendue (au moins un exemplaire, une carte jouée n'est pas comptée vendue). Bloquée = piochée mais ni jouée ni vendue.")
        lines.append("")
        lines.append("| Carte | Ex. | Piochée | WR piochée | WR sans | Écart | Jouée | WR jouée | Vendue | Bloquée | WR bloquée |")
        lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
        for row in mainRows(deck: deck, stats: stats, catalog: catalog) {
            let line = row.line
            lines.append("| \(cell(row.name)) | \(row.copies) | \(share(line.seen.games, stats.all.games)) | \(rate(line.seen.winRate)) | \(rate(stats.withoutRate(line.seen))) | \(points(row.delta)) | \(share(line.played.games, line.seen.games)) | \(rate(line.played.winRate)) | \(share(line.sold.games, line.seen.games)) | \(share(line.stuck.games, line.seen.games)) | \(rate(line.stuck.winRate)) |")
        }
        lines.append("")
        lines.append("| Légende | Appelée | Tour moyen | WR appelée | WR sans | Écart |")
        lines.append("|---|---|---|---|---|---|")
        for row in legendRows(deck: deck, stats: stats, catalog: catalog) {
            let line = row.line
            lines.append("| \(cell(row.name)) | \(share(line.called.games, stats.all.games)) | \(line.averageCallTurn.map { String(format: "%.1f", $0) } ?? "-") | \(rate(line.called.winRate)) | \(rate(stats.withoutRate(line.called))) | \(points(row.delta)) |")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
