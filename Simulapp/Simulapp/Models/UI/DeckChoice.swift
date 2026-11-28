enum DeckChoice: Hashable, RawRepresentable, Sendable {
    case unselected
    case random
    case deck(DeckEntry.ID)

    private static let randomKey = "#random"

    init(rawValue: String) {
        switch rawValue {
        case "": self = .unselected
        case Self.randomKey: self = .random
        default: self = .deck(rawValue)
        }
    }

    var rawValue: String {
        switch self {
        case .unselected: ""
        case .random: Self.randomKey
        case .deck(let id): id
        }
    }

    func resolve(in pool: [DeckEntry]) -> DeckEntry? {
        switch self {
        case .unselected: nil
        case .random: pool.randomElement()
        case .deck(let id): pool.first { $0.id == id }
        }
    }
}
