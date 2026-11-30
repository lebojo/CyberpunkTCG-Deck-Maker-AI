import Foundation
import SwiftData

final class SwiftDataDeckRepository: DeckRepository {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func fetchAll() throws -> [DeckDraft] {
        try context.fetch(FetchDescriptor<StoredDeck>(predicate: #Predicate { !$0.isRemoved })).map(\.draft)
    }

    func bundledStates() throws -> [DeckDraft.ID: BundledDeckState] {
        let stored = try context.fetch(FetchDescriptor<StoredDeck>(predicate: #Predicate { $0.bundleChecksum != nil }))
        return Dictionary(stored.compactMap { deck in deck.bundledState.map { (deck.identifier, $0) } }, uniquingKeysWith: { first, _ in first })
    }

    func upsert(_ drafts: [DeckDraft]) throws {
        guard !drafts.isEmpty else { return }
        try commit {
            let storedById = try stored(ids: drafts.map(\.id))
            for draft in drafts {
                if let stored = storedById[draft.id] {
                    stored.update(from: draft)
                } else {
                    context.insert(StoredDeck(draft))
                }
            }
        }
    }

    func delete(ids: [DeckDraft.ID]) throws {
        guard !ids.isEmpty else { return }
        try commit {
            for deck in try stored(ids: ids).values {
                if deck.bundleChecksum == nil {
                    context.delete(deck)
                } else {
                    deck.isRemoved = true
                }
            }
        }
    }

    func purge(ids: [DeckDraft.ID]) throws {
        guard !ids.isEmpty else { return }
        try commit {
            for deck in try stored(ids: ids).values { context.delete(deck) }
        }
    }

    private func stored(ids: [DeckDraft.ID]) throws -> [DeckDraft.ID: StoredDeck] {
        let decks = try context.fetch(FetchDescriptor<StoredDeck>(predicate: #Predicate { ids.contains($0.identifier) }))
        return Dictionary(decks.map { ($0.identifier, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private func commit(_ changes: () throws -> Void) throws {
        do {
            try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
