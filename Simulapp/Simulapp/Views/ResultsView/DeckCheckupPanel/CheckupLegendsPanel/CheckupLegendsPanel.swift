import SimCore
import SwiftUI

struct CheckupLegendsPanel: View {
    let legends: [DeckCheckup.Legend]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelTitle(title: "Légendes", symbol: "person.3.fill")
            Text("Impact = variation de la probabilité de victoire estimée par l'IA, en points ; décisif = impact d'au moins +\(Int(ImpactTally.swingThreshold * 100)) points.")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(legends) { legend in
                CheckupLegendRow(legend: legend)
            }
        }
        .panel()
    }
}
