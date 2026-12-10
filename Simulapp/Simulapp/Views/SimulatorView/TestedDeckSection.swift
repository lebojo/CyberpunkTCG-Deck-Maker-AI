import SwiftUI

struct TestedDeckSection: View {
    @Environment(SimulationModel.self) private var simulation
    @Environment(DeckLibrary.self) private var library

    private var opponentCount: Int {
        max(0, simulation.decks(in: library).count - 1)
    }

    var body: some View {
        @Bindable var simulation = simulation
        Section {
            Picker("Deck à tester", selection: $simulation.testedDeckId) {
                Text("Aucun").tag(DeckEntry.ID?.none)
                ForEach(library.groups, id: \.self) { group in
                    Section(group) {
                        ForEach(library.entries(in: group).filter(\.isValid)) { entry in
                            Text(entry.name).tag(Optional(entry.id))
                        }
                    }
                }
            }
            .pickerStyle(.navigationLink)
        } header: {
            Label("Deck à tester", systemImage: "stethoscope")
        } footer: {
            Text("Le deck affronte les \(opponentCount) autres decks valides de la bibliothèque.")
        }
    }
}
