import SimRunner
import SwiftUI

struct ModeSection: View {
    @Environment(SimulationModel.self) private var simulation

    var body: some View {
        @Bindable var simulation = simulation
        Section {
            Picker("Mode", selection: $simulation.mode) {
                ForEach(RunMode.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if simulation.mode == .tournament {
                NumberField(title: "Tournois", value: $simulation.tournamentCount)
                Picker("Format des matchs", selection: $simulation.options.bestOf) {
                    ForEach([1, 3, 5, 7], id: \.self) { Text("BO\($0)").tag($0) }
                }
            } else if simulation.mode != .trace {
                NumberField(title: "Parties par duel", value: $simulation.options.games)
            }
            NumberField(title: "Graine", value: $simulation.options.seed, minimum: 0)
            if simulation.mode != .trace {
                NumberField(title: "Cœurs utilisés", value: $simulation.options.workers)
            }
            if simulation.mode == .standard || simulation.mode == .gauntlet {
                Toggle("Statistiques par carte", isOn: $simulation.options.cardStats)
            }
            if simulation.mode == .standard {
                Toggle("Rejouer decks échangés (comparer 2 IA)", isOn: $simulation.options.swapSeats)
            }
        } header: {
            Label("Mode", systemImage: simulation.mode.symbol)
        }
    }
}
