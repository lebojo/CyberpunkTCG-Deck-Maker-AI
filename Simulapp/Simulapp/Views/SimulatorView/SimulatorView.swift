import SwiftUI

struct SimulatorView: View {
    @Environment(SimulationModel.self) private var simulation

    var body: some View {
        Form {
            if simulation.mode == .improve {
                TestedDeckSection()
            } else {
                DeckSelectionSection()
            }
            ModeSection()
        }
        .formStyle(.grouped)
        .navigationTitle("Simulateur")
        .safeAreaInset(edge: .bottom) {
            RunBar()
        }
    }
}
