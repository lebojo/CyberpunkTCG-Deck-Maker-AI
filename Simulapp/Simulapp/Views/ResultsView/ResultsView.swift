import SimCore
import SimRunner
import SwiftUI

struct ResultsView: View {
    let report: SimulationReport

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ResultSummary(report: report)
                ForEach(report.cardStats.indices, id: \.self) { index in
                    CardStatsPanel(entry: report.cardStats[index])
                }
                RawReportPanel(text: report.text)
            }
            .padding()
            .frame(maxWidth: 1000)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Résultats")
        .toolbar {
            if let markdown = report.markdown {
                ToolbarItem {
                    ShareLink(item: markdown, preview: SharePreview("Résultats DeckSim (Markdown)")) {
                        Label("Partager le Markdown", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
    }
}

struct ResultSummary: View {
    let report: SimulationReport

    var body: some View {
        let names = report.decks.map(\.name)
        switch report.result {
        case .duel(let stats):
            DuelPanel(names: names, stats: stats)
        case .seatSwap(let labels, let straight, let swapped):
            SeatSwapPanel(names: names, labels: labels, straight: straight, swapped: swapped)
        case .matrix(let scores):
            MatrixPanel(names: names, scores: scores)
        case .gauntlet(let duels):
            GauntletPanel(names: names, duels: duels)
        case .tournament(let stats, let bestOf):
            TournamentPanel(names: names, stats: stats, bestOf: bestOf)
        case .trace(let lines, let conclusion):
            TracePanel(lines: lines, conclusion: conclusion)
        }
    }
}

struct PanelTitle: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol).font(.zoneTitle)
    }
}

struct RawReportPanel: View {
    let text: String

    var body: some View {
        DisclosureGroup {
            ScrollView(.horizontal) {
                Text(text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .fixedSize()
                    .padding(.top, 8)
            }
        } label: {
            PanelTitle(title: "Rapport texte (identique au CLI)", symbol: "terminal.fill")
        }
        .panel()
    }
}

struct TracePanel: View {
    let lines: [String]
    let conclusion: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PanelTitle(title: conclusion.trimmingCharacters(in: .whitespacesAndNewlines), symbol: "list.bullet.rectangle")
            ForEach(lines.indices, id: \.self) { index in
                Text(lines[index])
                    .font(.logLine)
                    .foregroundStyle(lines[index].hasPrefix("---") ? Color.accentColor : Color.primary)
            }
        }
        .panel()
    }
}
