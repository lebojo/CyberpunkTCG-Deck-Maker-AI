import SwiftData
import SwiftUI

@main
struct SimulappApp: App {
    @State private var cards: CardLibrary
    @State private var decks: DeckLibrary
    @State private var selection = CardSelection()
    @State private var simulation = SimulationModel()
    @State private var match = MatchModel()
    private let container: ModelContainer

    init() {
        let cards = CardLibrary()
        let store = DeckStore.open()
        container = store.container
        _cards = State(initialValue: cards)
        _decks = State(initialValue: DeckLibrary(catalog: cards.catalog, repository: SwiftDataDeckRepository(context: store.container.mainContext), storageWarning: store.warning))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(cards)
                .environment(decks)
                .environment(selection)
                .environment(simulation)
                .environment(match)
        }
        .modelContainer(container)
    }
}
