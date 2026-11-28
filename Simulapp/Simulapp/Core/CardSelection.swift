import Observation
import SimCore

@Observable
final class CardSelection {
    var cardId: Int?
    var isInspectorPresented = false
    private(set) var actionCategories: Set<PlayerAction.Category> = []

    func inspect(_ id: Int, actions categories: Set<PlayerAction.Category> = []) {
        cardId = id
        actionCategories = categories
        isInspectorPresented = true
    }
}
