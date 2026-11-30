protocol DeckRepository {
    func fetchAll() throws -> [DeckDraft]
    func bundledStates() throws -> [DeckDraft.ID: BundledDeckState]
    func upsert(_ drafts: [DeckDraft]) throws
    func delete(ids: [DeckDraft.ID]) throws
    func purge(ids: [DeckDraft.ID]) throws
}
