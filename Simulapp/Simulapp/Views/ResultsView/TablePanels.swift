import Charts
import SimCore
import SwiftUI

struct GauntletPanel: View {
    let names: [String]
    let duels: [DuelStats]

    private var global: (score: Double, margin: Double, games: Int) {
        let games = duels.reduce(0) { $0 + $1.games }
        guard games > 0 else { return (0, 0, 0) }
        let score = duels.reduce(0.0) { $0 + $1.scoreA * Double($1.games) } / Double(games)
        return (score, 1.96 * (score * (1 - score) / Double(games)).squareRoot(), games)
    }

    private var rows: [ScoreRow] {
        duels.indices
            .map { ScoreRow(label: names[$0 + 1], score: duels[$0].scoreA, margin: duels[$0].confidenceMargin) }
            .sorted { $0.score < $1.score }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Gauntlet · \(names[0])", symbol: "target")
            HeroScore(name: "Win rate global · \(duels.count) adversaires · \(global.games) parties", score: global.score, margin: global.margin, alignment: .leading)
            ScoreChart(rows: rows)
        }
        .panel()
    }
}

struct MatrixPanel: View {
    let names: [String]
    let scores: [[Double?]]

    private var ranking: [ScoreRow] {
        names.indices.map { row in
            let values = scores[row].compactMap { $0 }
            return ScoreRow(label: names[row], score: values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count), margin: 0)
        }
        .sorted { $0.score > $1.score }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Classement · win rate moyen", symbol: "list.number")
            ScoreChart(rows: ranking)
            PanelTitle(title: "Matrice · ligne contre colonne", symbol: "square.grid.3x3.fill")
            MatrixHeatmap(names: names, scores: scores)
        }
        .panel()
    }
}

struct MatrixCell: Identifiable {
    let row: String
    let column: String
    let score: Double

    var id: String { row + "|" + column }
}

struct MatrixHeatmap: View {
    let names: [String]
    let scores: [[Double?]]

    private var cells: [MatrixCell] {
        names.indices.flatMap { row in
            names.indices.compactMap { column in
                scores[row][column].map { MatrixCell(row: "\(row + 1). \(names[row])", column: "#\(column + 1)", score: $0) }
            }
        }
    }

    var body: some View {
        Chart(cells) { cell in
            RectangleMark(x: .value("Adversaire", cell.column), y: .value("Deck", cell.row))
                .foregroundStyle(Color.winRate(cell.score).opacity(0.25 + abs(cell.score - 0.5) * 1.5))
                .annotation(position: .overlay) {
                    Text(cell.score.formatted(.percent.precision(.fractionLength(0))))
                        .font(.caption2.weight(.semibold))
                }
        }
        .chartXScale(domain: names.indices.map { "#\($0 + 1)" })
        .chartYScale(domain: names.indices.map { "\($0 + 1). \(names[$0])" })
        .frame(height: CGFloat(names.count) * 34 + 30)
    }
}

struct TournamentPanel: View {
    let names: [String]
    let stats: TournamentStats
    let bestOf: Int

    private var rows: [ScoreRow] {
        let count = Double(max(1, stats.tournaments))
        return names.indices.map { index in
            let share = Double(stats.titles[index]) / count
            return ScoreRow(label: names[index], score: share, margin: 1.96 * (share * (1 - share) / count).squareRoot())
        }
        .sorted { $0.score > $1.score }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "\(stats.tournaments) tournois · BO\(bestOf)", symbol: "trophy.fill")
            TournamentPodium(rows: Array(rows.prefix(3)))
            Chart(rows) { row in
                BarMark(x: .value("Titres", row.score), y: .value("Deck", row.label))
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(4)
                    .annotation(position: .trailing) {
                        Text(row.score.percentText).font(.caption2.weight(.semibold)).monospacedDigit()
                    }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel { Text((value.as(Double.self) ?? 0).formatted(.percent)) }
                }
            }
            .frame(height: CGFloat(rows.count) * 30 + 40)
        }
        .panel()
    }
}

struct TournamentPodium: View {
    let rows: [ScoreRow]

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { rank, row in
                VStack(spacing: 4) {
                    Image(systemName: rank == 0 ? "crown.fill" : "medal.fill")
                        .foregroundStyle(rank == 0 ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                    Text(row.score.percentText).font(.statNumber)
                    Text(row.label).font(.caption).lineLimit(2).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(.background.tertiary, in: .rect(cornerRadius: 14))
            }
        }
    }
}
