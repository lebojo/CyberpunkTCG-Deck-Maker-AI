import Foundation
import SimCore

struct DeckEntry: Identifiable, Hashable {
    let draft: DeckDraft
    let deck: DeckList

    var id: String { draft.id }
    var group: String { draft.group }
    var name: String { deck.name }
    var isValid: Bool { deck.problems.isEmpty }
    var problems: String { deck.problems.joined(separator: " ; ") }
    var isFinal: Bool { draft.source == .final }
    var isGauntletOpponent: Bool { draft.source.isGauntletOpponent }

    static func == (lhs: DeckEntry, rhs: DeckEntry) -> Bool {
        lhs.draft == rhs.draft
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(draft.id)
    }

    func precedes(_ other: DeckEntry) -> Bool {
        if group != other.group { return group.localizedStandardCompare(other.group) == .orderedAscending }
        return name.localizedStandardCompare(other.name) == .orderedAscending
    }
}
