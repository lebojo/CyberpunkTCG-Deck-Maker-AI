import Charts
import SimCore
import SwiftUI

struct DuelPanel: View {
    let names: [String]
    let stats: DuelStats

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Duel · \(stats.games) parties", symbol: "person.2.fill")
            HStack(alignment: .top) {
                HeroScore(name: names[0], score: stats.scoreA, margin: stats.confidenceMargin, alignment: .leading)
                Spacer()
                HeroScore(name: names[1], score: 1 - stats.scoreA, margin: stats.confidenceMargin, alignment: .trailing)
            }
            SplitBar(share: stats.scoreA)
            DuelFacts(name: names[0], stats: stats)
        }
        .panel()
    }
}

struct HeroScore: View {
    let name: String
    let score: Double
    let margin: Double
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(score.percentText)
                .font(.heroNumber)
                .foregroundStyle(Color.winRate(score))
            Text("± \(margin.percentText)").font(.caption).foregroundStyle(.secondary)
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(2)
        }
    }
}

struct SplitBar: View {
    let share: Double

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 2) {
                Rectangle().fill(Color.accentColor).frame(width: proxy.size.width * share)
                Rectangle().fill(.quaternary)
            }
            .clipShape(.capsule)
            .overlay {
                Rectangle().fill(.primary.opacity(0.5)).frame(width: 2).offset(y: 0)
            }
        }
        .frame(height: 14)
    }
}

struct DuelFacts: View {
    let name: String
    let stats: DuelStats

    var body: some View {
        FlowPills {
            if let first = stats.winsAWhenFirst.share(of: stats.gamesAWhenFirst) {
                StatPill(symbol: "1.circle.fill", text: "\(name.prefix(20)) en premier \(first.percentText)")
            }
            if let second = stats.winsAWhenSecond.share(of: stats.gamesAWhenSecond) {
                StatPill(symbol: "2.circle.fill", text: "en second \(second.percentText)")
            }
            StatPill(symbol: "clock.fill", text: String(format: "%.1f tours", Double(stats.turnSum) / Double(max(1, stats.games))))
            if stats.draws > 0 {
                StatPill(symbol: "equal.circle.fill", text: "\(stats.draws) égalités")
            }
            ForEach(stats.reasons.sorted { $0.value > $1.value }, id: \.key) { reason, count in
                StatPill(symbol: "flag.checkered", text: "\(reason) \((count.share(of: stats.games) ?? 0).percentText)")
            }
        }
    }
}

struct FlowPills<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { content }
            VStack(alignment: .leading, spacing: 6) { content }
        }
    }
}

struct SeatSwapPanel: View {
    let names: [String]
    let labels: [String]
    let straight: DuelStats
    let swapped: DuelStats

    var body: some View {
        let summary = Report.seatSwapSummary(straight: straight, swapped: swapped)
        let rows = [
            ScoreRow(label: "avec \(names[0])", score: straight.scoreA, margin: straight.confidenceMargin),
            ScoreRow(label: "avec \(names[1])", score: swapped.scoreA, margin: swapped.confidenceMargin),
        ]
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "IA \(labels[0]) contre IA \(labels[1])", symbol: "arrow.left.arrow.right")
            HeroScore(name: "IA \(labels[0]) au total · \(summary.games) parties", score: summary.score, margin: summary.margin, alignment: .leading)
            ScoreChart(rows: rows)
        }
        .panel()
    }
}

struct ScoreRow: Identifiable {
    let label: String
    let score: Double
    let margin: Double

    var id: String { label }
}

struct ScoreChart: View {
    let rows: [ScoreRow]

    var body: some View {
        Chart(rows) { row in
            BarMark(x: .value("Win rate", row.score), y: .value("Deck", row.label))
                .foregroundStyle(Color.winRate(row.score).gradient)
                .cornerRadius(4)
                .annotation(position: .trailing) {
                    Text(row.score.percentText).font(.caption2.weight(.semibold)).monospacedDigit()
                }
            RuleMark(xStart: .value("Bas", max(0, row.score - row.margin)), xEnd: .value("Haut", min(1, row.score + row.margin)), y: .value("Deck", row.label))
                .foregroundStyle(.primary.opacity(0.5))
                .lineStyle(StrokeStyle(lineWidth: 1.5))
            RuleMark(x: .value("50 %", 0.5))
                .foregroundStyle(.secondary)
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .chartXScale(domain: 0...1)
        .chartXAxis {
            AxisMarks(values: [0, 0.25, 0.5, 0.75, 1]) { value in
                AxisGridLine()
                AxisValueLabel { Text((value.as(Double.self) ?? 0).formatted(.percent)) }
            }
        }
        .frame(height: CGFloat(rows.count) * 30 + 40)
    }
}
