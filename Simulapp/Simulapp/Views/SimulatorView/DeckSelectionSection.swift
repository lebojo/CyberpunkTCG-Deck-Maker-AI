import SwiftUI
import UniformTypeIdentifiers

struct DeckSelectionSection: View {
    @Environment(SimulationModel.self) private var simulation
    @Environment(DeckLibrary.self) private var library
    @State private var isImporting = false

    var body: some View {
        @Bindable var simulation = simulation
        Section {
            if simulation.deckIds.isEmpty {
                ContentUnavailableView {
                    Label("Aucun deck", systemImage: "rectangle.stack.badge.plus")
                } description: {
                    Text("2 decks pour un duel, 3 ou plus pour une matrice.")
                }
            }
            ForEach(Array(simulation.deckIds.enumerated()), id: \.element) { index, id in
                SelectedDeckRow(entry: library.entry(id), position: index + 1, isHero: index == 0 && simulation.mode == .gauntlet)
            }
            .onMove { simulation.deckIds.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { simulation.deckIds.remove(atOffsets: $0) }
            HStack {
                NavigationLink {
                    DeckPickerView(selection: $simulation.deckIds)
                } label: {
                    Label("Choisir les decks", systemImage: "plus.circle.fill")
                }
            }
            if simulation.mode == .gauntlet {
                Button("Ajouter le gauntlet (\(library.gauntletOpponents.count) decks, sans les finaux)", systemImage: "target") {
                    let hero = simulation.deckIds.first
                    for entry in library.gauntletOpponents where entry.id != hero && !simulation.deckIds.contains(entry.id) {
                        simulation.deckIds.append(entry.id)
                    }
                }
            }
            Button("Importer des decklists .txt…", systemImage: "square.and.arrow.down") {
                library.clearError()
                isImporting = true
            }
            if let error = library.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
            }
        } header: {
            Label("Decks · \(simulation.deckIds.count)", systemImage: "rectangle.stack.fill")
        } footer: {
            Text(simulation.mode == .gauntlet ? "Le deck n° 1 affronte tous les autres. Glisser pour réordonner." : "Glisser pour réordonner, balayer pour retirer.")
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.plainText], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { library.importDecks(from: urls) }
        }
    }
}

struct SelectedDeckRow: View {
    let entry: DeckEntry?
    let position: Int
    let isHero: Bool

    var body: some View {
        if let entry {
            HStack(spacing: 12) {
                Text("\(position)")
                    .font(.badge)
                    .frame(width: 24, height: 24)
                    .background(isHero ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary), in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.name).font(.body.weight(.semibold)).lineLimit(1)
                    Text(entry.isValid ? entry.group : entry.problems)
                        .font(.caption)
                        .foregroundStyle(entry.isValid ? Color.secondary : Color.red)
                        .lineLimit(1)
                }
                Spacer()
                DeckColorDots(deck: entry.deck)
            }
        } else {
            Text("Deck introuvable").foregroundStyle(.secondary)
        }
    }
}
