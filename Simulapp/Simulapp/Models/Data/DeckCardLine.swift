nonisolated struct DeckCardLine: Codable, Hashable, Identifiable, Sendable {
    var name: String
    var quantity: Int

    var id: String { name }
}
