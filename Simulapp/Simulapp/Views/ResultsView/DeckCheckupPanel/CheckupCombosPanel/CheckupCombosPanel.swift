import SimCore
import SwiftUI

struct CheckupCombosPanel: View {
    let combos: [DeckCheckup.Combo]
    let antiCombos: [DeckCheckup.Combo]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: "Combos et anti-combos", symbol: "link")
            Text("Gain quand les deux cartes sont parmi les 10 premières cartes piochées, au-delà de chacune seule, en points (marge à 95 %).")
                .font(.caption)
                .foregroundStyle(.secondary)
            ComboList(title: "Combos", combos: combos)
            ComboList(title: "Anti-combos", combos: antiCombos)
        }
        .panel()
    }
}
