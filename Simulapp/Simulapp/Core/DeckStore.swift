import Foundation
import SwiftData

enum DeckStore {
    struct Opened {
        let container: ModelContainer
        let warning: String?
    }

    static func open() -> Opened {
        do {
            return Opened(container: try ModelContainer(for: StoredDeck.self), warning: nil)
        } catch {
            let warning = "Base des decks illisible (\(error.localizedDescription)). Les modifications ne seront pas conservées après fermeture."
            return Opened(container: temporaryContainer(), warning: warning)
        }
    }

    private static func temporaryContainer() -> ModelContainer {
        do {
            return try ModelContainer(for: StoredDeck.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        } catch {
            fatalError("SwiftData indisponible : \(error)")
        }
    }
}
