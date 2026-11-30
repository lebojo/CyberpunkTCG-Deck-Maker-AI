import SwiftUI
import UniformTypeIdentifiers

struct DeckListView: View {
    @Environment(DeckLibrary.self) private var library
    @State private var query = ""
    @State private var isImporting = false
    @State private var isPasting = false
    @State private var openedDeck: DeckDraft?

    var body: some View {
        List {
            if let warning = library.storageWarning {
                Label(warning, systemImage: "externaldrive.badge.exclamationmark").foregroundStyle(.orange)
            }
            if let error = library.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
            }
            ForEach(library.groups, id: \.self) { group in
                DeckListSection(group: group, query: query)
            }
        }
        .overlay {
            if library.entries.isEmpty {
                ContentUnavailableView("Aucun deck", systemImage: "square.stack.3d.up.slash", description: Text("Créer un deck ou importer une decklist."))
            }
        }
        .searchable(text: $query, prompt: "Nom du deck")
        .navigationTitle("Decks")
        .navigationDestination(for: DeckDraft.self) { DeckEditorView(original: $0) }
        .navigationDestination(item: $openedDeck) { DeckEditorView(original: $0) }
        .toolbar {
            ToolbarItem {
                DeckAddMenu(isImporting: $isImporting, isPasting: $isPasting, openedDeck: $openedDeck)
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.plainText], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { library.importDecks(from: urls) }
        }
        .sheet(isPresented: $isPasting, onDismiss: library.clearError) {
            NavigationStack {
                DeckPasteView(openedDeck: $openedDeck)
            }
            .sheetFrame()
        }
    }
}
