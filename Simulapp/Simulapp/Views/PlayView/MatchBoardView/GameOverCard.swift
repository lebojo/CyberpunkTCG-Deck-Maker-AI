import SimCore
import SwiftUI

struct GameOverCard: View {
    @Environment(MatchModel.self) private var match
    @Environment(CardLibrary.self) private var cards

    let snapshot: GameSnapshot

    private var title: String {
        switch snapshot.outcome {
        case .win(let player, _): player == snapshot.viewer ? "Victoire !" : "Défaite"
        case .draw: "Égalité"
        case .ongoing: ""
        }
    }

    private var symbol: String {
        switch snapshot.outcome {
        case .win(let player, _): player == snapshot.viewer ? "trophy.fill" : "xmark.octagon.fill"
        default: "equal.circle.fill"
        }
    }

    private var reason: String {
        switch snapshot.outcome {
        case .win(_, let reason), .draw(let reason): reason.frenchText
        case .ongoing: ""
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 54))
                .foregroundStyle(.tint)
                .symbolEffect(.bounce, value: title)
            Text(title).font(.largeTitle.bold())
            Text("\(reason) · tour \(snapshot.round)").foregroundStyle(.secondary)
            Text("Gigs \(snapshot.me.gigs.count) – \(snapshot.rival.gigs.count)").font(.statNumber)
            HStack {
                Button("Autres decks", systemImage: "rectangle.stack") { match.reset() }
                    .buttonStyle(.bordered)
                Button("Revanche", systemImage: "arrow.counterclockwise") { match.rematch(catalog: cards.catalog) }
                    .buttonStyle(.borderedProminent)
                    .disabled(!match.canRematch)
            }
            .controlSize(.large)
        }
        .padding(28)
        .background(.regularMaterial, in: .rect(cornerRadius: 28))
        .shadow(radius: 30)
        .padding()
    }
}

extension WinReason {
    var frenchText: String {
        switch self {
        case .gigsAtStart: "7 Gigs au début du tour"
        case .gigsInOvertime: "7 Gigs en Overtime"
        case .deckOut: "pioche vide"
        case .turnLimit: "limite de tours"
        case .tieInOvertime: "égalité en Overtime"
        }
    }
}
