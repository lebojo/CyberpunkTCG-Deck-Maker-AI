import SimCore
import SwiftUI

struct CheckupColorsPanel: View {
    let groups: [DeckCheckup.ColorGroup]
    let weaknesses: [DeckCheckup.ColorGroup]
    let strengths: [DeckCheckup.ColorGroup]

    private var rows: [ScoreRow] {
        groups.map { ScoreRow(label: "\($0.id) · \($0.decks) decks", score: $0.score, margin: $0.margin) }
    }

    private var weaknessCodes: String {
        weaknesses.isEmpty ? String(localized: "aucune") : weaknesses.map(\.id).joined(separator: ", ")
    }

    private var strengthCodes: String {
        strengths.isEmpty ? String(localized: "aucune") : strengths.map(\.id).joined(separator: ", ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Forces et faiblesses par couleurs", symbol: "paintpalette.fill")
            FlowPills {
                StatPill(symbol: "arrow.down.right.circle.fill", text: "Sous ta moyenne : \(weaknessCodes)", tint: .cardRed)
                StatPill(symbol: "arrow.up.right.circle.fill", text: "Au-dessus de ta moyenne : \(strengthCodes)", tint: .cardGreen)
            }
            ScoreChart(rows: rows)
        }
        .panel()
    }
}
