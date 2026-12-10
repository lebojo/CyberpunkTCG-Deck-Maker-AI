import SimCore
import SwiftUI

struct DeckCheckupPanel: View {
    let checkup: DeckCheckup

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                PanelTitle(title: "Bilan · \(checkup.deckName) (\(checkup.colors))", symbol: "stethoscope")
                HeroScore(name: "\(checkup.games) parties contre \(checkup.opponents.count) decks", score: checkup.score, margin: checkup.margin, alignment: .leading)
            }
            .panel()
            CheckupColorsPanel(groups: checkup.colorGroups, weaknesses: checkup.weaknesses, strengths: checkup.strengths)
            CheckupOpponentsPanel(opponents: checkup.opponents)
            CheckupCardsPanel(cards: checkup.cards)
            CheckupLegendsPanel(legends: checkup.legends)
            CheckupCombosPanel(combos: checkup.combos, antiCombos: checkup.antiCombos)
        }
    }
}
