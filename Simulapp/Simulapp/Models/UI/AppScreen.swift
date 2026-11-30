enum AppScreen: String, CaseIterable, Identifiable, Sendable {
    case simulator
    case play
    case decks
    case cards

    var id: Self { self }

    var title: String {
        switch self {
        case .simulator: "Simulateur"
        case .play: "Jouer contre l'IA"
        case .decks: "Decks"
        case .cards: "Cartes"
        }
    }

    var icon: String {
        switch self {
        case .simulator: "chart.bar.xaxis"
        case .play: "gamecontroller.fill"
        case .decks: "square.stack.3d.up.fill"
        case .cards: "rectangle.stack.fill"
        }
    }
}
