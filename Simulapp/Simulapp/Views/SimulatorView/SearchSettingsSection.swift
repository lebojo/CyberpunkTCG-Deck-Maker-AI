import SimRunner
import SwiftUI

struct SearchSettingsSection: View {
    @Environment(SimulationModel.self) private var simulation

    var body: some View {
        @Bindable var simulation = simulation
        Section {
            DisclosureGroup("Recherche") {
                NumberField(title: "Mains adverses tirées", value: $simulation.options.samples)
                NumberField(title: "Tours projetés", value: $simulation.options.depth)
                NumberField(title: "Coups approfondis", value: $simulation.options.shortlist)
                NumberField(title: "Budget adversaire simulé", value: $simulation.options.opponentBudget, minimum: 0)
            }
            DisclosureGroup("MCTS") {
                NumberField(title: "Itérations", value: $simulation.options.iterations)
                NumberField(title: "Mondes", value: $simulation.options.worlds)
                LabeledContent("Exploration") {
                    TextField("Exploration", value: $simulation.options.exploration, format: .number.precision(.fractionLength(0...3)))
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                        .frame(maxWidth: 140)
                }
            }
            DisclosureGroup("Blocages anticipés") {
                NumberField(title: "Mondes par blocage", value: $simulation.options.blockSamples)
                NumberField(title: "Tours projetés", value: $simulation.options.blockDepth, minimum: 0)
            }
            DisclosureGroup("Outils de dev") {
                Picker("Ancienne IA", selection: $simulation.options.oldSeats) {
                    ForEach(OldSeats.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Toggle("Bluff du 1er deck seulement (A/B)", isOn: $simulation.bluffOnFirstSeatOnly)
            }
        } header: {
            Label("Réglages avancés", systemImage: "slider.horizontal.3")
        }
    }
}
