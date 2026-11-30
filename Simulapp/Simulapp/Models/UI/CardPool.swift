import SimCore

enum CardPool: Hashable, Identifiable, Sendable {
    case legends
    case main

    var id: Self { self }

    var title: String {
        switch self {
        case .legends: "Ajouter une Légende"
        case .main: "Ajouter des cartes"
        }
    }

    func contains(_ kind: CardKind) -> Bool {
        switch self {
        case .legends: kind == .legend
        case .main: kind != .legend
        }
    }
}
