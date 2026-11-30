import SwiftUI

struct DeckAddMenu: View {
    @Environment(DeckLibrary.self) private var library

    @Binding var isImporting: Bool
    @Binding var isPasting: Bool
    @Binding var openedDeck: DeckDraft?

    var body: some View {
        Menu {
            Button("Nouveau deck", systemImage: "plus") {
                openedDeck = .blank(in: DeckLibrary.customGroup)
            }
            Button("Importer des fichiers .txt…", systemImage: "square.and.arrow.down") {
                isImporting = true
            }
            Button("Coller une decklist…", systemImage: "doc.on.clipboard") {
                isPasting = true
            }
            Divider()
            ShareLink(items: library.allFiles, preview: { SharePreview($0.fileName) }) {
                Label("Tout exporter", systemImage: "square.and.arrow.up.on.square")
            }
            Button("Restaurer les decks fournis", systemImage: "arrow.counterclockwise") {
                library.restoreBundledDecks()
            }
        } label: {
            Label("Ajouter", systemImage: "plus")
        }
    }
}
