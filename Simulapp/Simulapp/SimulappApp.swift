import SwiftUI

@main
struct SimulappApp: App {
    @State private var cards: CardLibrary
    @State private var decks: DeckLibrary
    @State private var selection = CardSelection()
    @State private var simulation = SimulationModel()
    @State private var match = MatchModel()

    init() {
        let cards = CardLibrary()
        _cards = State(initialValue: cards)
        _decks = State(initialValue: DeckLibrary(catalog: cards.catalog))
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
    }
}
