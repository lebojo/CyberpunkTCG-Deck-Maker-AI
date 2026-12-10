import SimCore
import SwiftUI

struct RunBar: View {
    @Environment(SimulationModel.self) private var simulation
    @Environment(DeckLibrary.self) private var library
    @Environment(CardLibrary.self) private var cards

    private var decks: [DeckEntry] {
        simulation.decks(in: library)
    }

    var body: some View {
        let message = simulation.validationMessage(decks: decks)
        VStack(spacing: 10) {
            if simulation.isRunning, let progress = simulation.progress {
                LiveProgressView(snapshot: progress)
            }
            HStack(spacing: 12) {
                RunStatusText(message: message, deckCount: decks.count)
                Spacer()
                RunResultsLink()
                if simulation.isRunning {
                    Button("Annuler", systemImage: "stop.fill", role: .destructive) { simulation.cancel() }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                } else {
                    Button {
                        simulation.start(decks: decks, catalog: cards.catalog)
                    } label: {
                        Label("Lancer", systemImage: "play.fill").font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(message != nil)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

struct RunStatusText: View {
    @Environment(SimulationModel.self) private var simulation

    let message: String?
    let deckCount: Int

    var body: some View {
        switch simulation.status {
        case .failed(let error):
            Label(error, systemImage: "xmark.octagon.fill").foregroundStyle(.red).font(.caption).lineLimit(3)
        default:
            if let message, !simulation.isRunning {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .lineLimit(3)
            } else {
                Label(simulation.summary(deckCount: deckCount), systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }
}

struct RunResultsLink: View {
    @Environment(SimulationModel.self) private var simulation

    var body: some View {
        if let report = simulation.report {
            NavigationLink {
                ResultsView(report: report)
            } label: {
                Label("Résultats", systemImage: "chart.bar.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }
}

struct LiveProgressView: View {
    let snapshot: ProgressSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(snapshot.fraction.percentText).font(.statNumber)
                Spacer()
                Text(details).font(.caption).foregroundStyle(.secondary).monospacedDigit()
            }
            ProgressView(value: snapshot.fraction)
                .tint(.accentColor)
            HStack(spacing: 8) {
                ForEach(Array(LiveDashboard.rankedIndices(snapshot).prefix(3).enumerated()), id: \.offset) { rank, index in
                    StatPill(symbol: rank == 0 ? "crown.fill" : "\(rank + 1).circle", text: "\(snapshot.deckNames[index].prefix(18)) \(snapshot.decks[index].gameWinRate.percentText)",
                             tint: rank == 0 ? .accentColor : .secondary)
                }
            }
        }
    }

    private var details: String {
        var parts = ["\(snapshot.gamesDone) parties", LiveDashboard.duration(snapshot.elapsed), String(format: "%.1f parties/s", snapshot.gamesPerSecond)]
        if let eta = snapshot.etaSeconds { parts.append("reste ~\(LiveDashboard.duration(eta))") }
        return parts.joined(separator: " · ")
    }
}
