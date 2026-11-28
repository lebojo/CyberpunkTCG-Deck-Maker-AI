import SimCore

struct DeckEntry: Identifiable, Hashable {
    let id: String
    let group: String
    let deck: DeckList
    var source: String?

    var name: String { deck.name }
    var isValid: Bool { deck.problems.isEmpty }
    var problems: String { deck.problems.joined(separator: " ; ") }
    var isFinal: Bool { source == "final" }
    var isGauntletOpponent: Bool { source != nil && !isFinal }

    static func == (lhs: DeckEntry, rhs: DeckEntry) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
