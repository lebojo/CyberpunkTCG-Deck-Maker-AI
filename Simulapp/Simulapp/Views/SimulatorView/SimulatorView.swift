import SwiftUI

struct SimulatorView: View {
    var body: some View {
        Form {
            DeckSelectionSection()
            ModeSection()
        }
        .formStyle(.grouped)
        .navigationTitle("Simulateur")
        .safeAreaInset(edge: .bottom) {
            RunBar()
        }
    }
}
