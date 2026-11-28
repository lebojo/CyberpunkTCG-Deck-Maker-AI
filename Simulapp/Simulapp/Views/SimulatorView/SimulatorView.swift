import SwiftUI

struct SimulatorView: View {
    var body: some View {
        Form {
            DeckSelectionSection()
            ModeSection()
            AISection()
            SearchSettingsSection()
        }
        .formStyle(.grouped)
        .navigationTitle("Simulateur")
        .safeAreaInset(edge: .bottom) {
            RunBar()
        }
    }
}
