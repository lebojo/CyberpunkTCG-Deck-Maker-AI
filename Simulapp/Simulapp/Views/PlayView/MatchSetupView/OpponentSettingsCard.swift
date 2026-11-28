import SimRunner
import SwiftUI

struct OpponentSettingsCard: View {
    @Binding var ai: SeatAI
    @Binding var blockLookahead: Bool
    @Binding var bluff: Bool
    @Binding var first: FirstPlayerChoice

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Réglages de la partie", systemImage: "slider.horizontal.3").font(.zoneTitle)
            LabeledContent("Niveau de l'IA") {
                Picker("Niveau de l'IA", selection: $ai) {
                    ForEach(SeatAI.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            LabeledContent("Premier joueur") {
                Picker("Premier joueur", selection: $first) {
                    ForEach(FirstPlayerChoice.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            if ai == .search {
                Toggle("Blocages anticipés", isOn: $blockLookahead)
            }
            if ai != .greedy {
                Toggle("L'IA peut bluffer", isOn: $bluff)
            }
            Text("Les cibles d'effets, les choix de mode et les réactions Quick sont choisis pour vous par l'heuristique.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .panel()
    }
}
