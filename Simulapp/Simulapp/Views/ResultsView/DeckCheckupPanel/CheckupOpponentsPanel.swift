import SimCore
import SwiftUI

struct CheckupOpponentsPanel: View {
    let opponents: [DeckCheckup.Opponent]

    private var worst: [ScoreRow] {
        opponents.prefix(5).map(scoreRow)
    }

    private var best: [ScoreRow] {
        opponents.suffix(5).reversed().map(scoreRow)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Pires adversaires", symbol: "hand.thumbsdown.fill")
            ScoreChart(rows: worst)
            PanelTitle(title: "Meilleurs adversaires", symbol: "hand.thumbsup.fill")
            ScoreChart(rows: best)
        }
        .panel()
    }

    private func scoreRow(_ opponent: DeckCheckup.Opponent) -> ScoreRow {
        ScoreRow(label: "\(opponent.name) · \(opponent.colors)", score: opponent.score, margin: 0)
    }
}
