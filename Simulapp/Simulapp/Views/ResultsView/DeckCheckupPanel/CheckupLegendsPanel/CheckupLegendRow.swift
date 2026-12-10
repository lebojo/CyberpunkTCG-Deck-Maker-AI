import SimCore
import SwiftUI

struct CheckupLegendRow: View {
    let legend: DeckCheckup.Legend

    private var turnText: String {
        legend.averageCallTurn.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–"
    }

    private var abilityUsesText: String {
        legend.abilityUsesPerGame.formatted(.number.precision(.fractionLength(2)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            CardNameButton(cardId: legend.id)
                .font(.subheadline.weight(.semibold))
            FlowPills {
                StatPill(symbol: "megaphone.fill", text: "Appelée \(legend.calledRate.percentText)")
                StatPill(symbol: "clock.fill", text: "Tour \(turnText)")
                StatPill(symbol: "bolt.fill", text: "Appel : impact \(legend.callImpact.pointsText), décisif \(legend.callSwingRate.percentText)")
                if legend.abilityUsesPerGame > 0 {
                    StatPill(symbol: "sparkles", text: "Capacité : \(abilityUsesText) par partie, impact \(legend.abilityImpact.pointsText), décisive \(legend.abilitySwingRate.percentText)")
                }
                if legend.goSoloRate > 0 {
                    StatPill(symbol: "figure.walk", text: "Go Solo \(legend.goSoloRate.percentText)")
                }
            }
        }
    }
}
