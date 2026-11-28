import SimRunner
import SwiftUI

struct AISection: View {
    @Environment(SimulationModel.self) private var simulation

    var body: some View {
        @Bindable var simulation = simulation
        Section {
            Picker("IA", selection: $simulation.options.ai) {
                ForEach(MainAI.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            Picker("IA du 2e siège", selection: $simulation.secondSeat) {
                ForEach(SecondSeatChoice.allCases) { Text($0.title).tag($0) }
            }
            Picker("Blocages anticipés", selection: $simulation.blockLookahead) {
                ForEach(BlockLookaheadChoice.allCases) { Text($0.title).tag($0) }
            }
            Toggle("Bluff", isOn: $simulation.options.bluff)
        } header: {
            Label("Intelligence artificielle", systemImage: "cpu.fill")
        } footer: {
            Text("Versus : 1er deck en recherche contre 2e en gloutonne. Les sièges asymétriques sont refusés en matrice.")
        }
    }
}
