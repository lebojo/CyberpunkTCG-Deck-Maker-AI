import Charts
import SimCore
import SimRunner
import SwiftUI

struct CardStatsPanel: View {
    @Environment(CardLibrary.self) private var cards

    let entry: DeckCardStats

    var body: some View {
        let main = CardUsageReport.mainRows(deck: entry.deck, stats: entry.stats, catalog: cards.catalog)
        let legends = CardUsageReport.legendRows(deck: entry.deck, stats: entry.stats, catalog: cards.catalog)
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Cartes de \(entry.deck.name) · WR \(entry.stats.all.winRate.percentText)", symbol: "rectangle.stack.fill")
            Text("Écart = WR quand la carte est piochée − WR quand elle ne l'est pas, en points (corrélation, pas causalité).")
                .font(.caption)
                .foregroundStyle(.secondary)
            DeltaChart(rows: main + legends)
            CardStatsTable(main: main, legends: legends, stats: entry.stats)
        }
        .panel()
    }
}

struct DeltaChart: View {
    let rows: [CardUsageReport.Row]

    private var plotted: [CardUsageReport.Row] {
        rows.filter { $0.delta != nil }.sorted { ($0.delta ?? 0) > ($1.delta ?? 0) }
    }

    var body: some View {
        Chart(plotted, id: \.cardId) { row in
            BarMark(x: .value("Écart", (row.delta ?? 0) * 100), y: .value("Carte", row.name))
                .foregroundStyle((row.delta ?? 0) >= 0 ? Color.cardGreen.gradient : Color.cardRed.gradient)
                .cornerRadius(3)
        }
        .chartXAxisLabel("points de win rate")
        .frame(height: CGFloat(plotted.count) * 20 + 40)
    }
}

struct CardStatsTable: View {
    let main: [CardUsageReport.Row]
    let legends: [CardUsageReport.Row]
    let stats: CardUsageStats

    var body: some View {
        DisclosureGroup("Tableau détaillé") {
            ScrollView(.horizontal) {
                Grid(alignment: .trailing, horizontalSpacing: 14, verticalSpacing: 6) {
                    GridRow {
                        Text("Carte").gridColumnAlignment(.leading)
                        Text("Ex.")
                        Text("Piochée")
                        Text("WR pioch.")
                        Text("WR sans")
                        Text("Écart")
                        Text("Jouée")
                        Text("WR jouée")
                        Text("Vendue")
                        Text("Bloquée")
                        Text("WR bloq.")
                    }
                    .font(.caption.bold())
                    ForEach(main, id: \.cardId) { row in
                        GridRow {
                            CardNameButton(cardId: row.cardId)
                            Text(String(row.copies))
                            Text(row.line.seen.games.share(of: stats.all.games).percentText)
                            Text(row.line.seen.winRate.percentText)
                            Text(stats.withoutRate(row.line.seen).percentText)
                            DeltaText(delta: row.delta)
                            Text(row.line.played.games.share(of: row.line.seen.games).percentText)
                            Text(row.line.played.winRate.percentText)
                            Text(row.line.sold.games.share(of: row.line.seen.games).percentText)
                            Text(row.line.stuck.games.share(of: row.line.seen.games).percentText)
                            Text(row.line.stuck.winRate.percentText)
                        }
                        .font(.caption)
                        .monospacedDigit()
                    }
                    Divider()
                    GridRow {
                        Text("Légende").gridColumnAlignment(.leading)
                        Text("")
                        Text("Appelée")
                        Text("Tour moy.")
                        Text("WR appelée")
                        Text("Écart")
                    }
                    .font(.caption.bold())
                    ForEach(legends, id: \.cardId) { row in
                        GridRow {
                            CardNameButton(cardId: row.cardId)
                            Text("")
                            Text(row.line.called.games.share(of: stats.all.games).percentText)
                            Text(row.line.averageCallTurn.map { String(format: "%.1f", $0) } ?? "–")
                            Text(row.line.called.winRate.percentText)
                            DeltaText(delta: row.delta)
                        }
                        .font(.caption)
                        .monospacedDigit()
                    }
                }
                .padding(.vertical, 8)
            }
        }
    }
}

struct DeltaText: View {
    let delta: Double?

    var body: some View {
        Text(delta.pointsText)
            .fontWeight(.semibold)
            .foregroundStyle(delta.map { $0 >= 0 ? Color.cardGreen : Color.cardRed } ?? .secondary)
    }
}
