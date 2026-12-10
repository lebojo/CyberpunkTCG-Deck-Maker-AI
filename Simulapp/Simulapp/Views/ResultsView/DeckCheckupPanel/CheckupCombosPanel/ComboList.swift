import SimCore
import SwiftUI

struct ComboList: View {
    let title: LocalizedStringKey
    let combos: [DeckCheckup.Combo]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            if combos.isEmpty {
                Text("Aucun").foregroundStyle(.secondary)
            }
            ForEach(combos) { combo in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(combo.firstName) + \(combo.secondName)").lineLimit(2)
                        Text("\(combo.gamesTogether) parties ensemble").font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    DeltaText(delta: combo.synergy)
                    Text("± \((combo.margin * 100).formatted(.number.precision(.fractionLength(1))))")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .monospacedDigit()
            }
        }
    }
}
