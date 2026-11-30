import SwiftUI

struct DeckPasteView: View {
    @Environment(DeckLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @Binding var openedDeck: DeckDraft?

    var body: some View {
        Form {
            Section {
                TextEditor(text: $text)
                    .font(.logLine)
                    .frame(minHeight: 260)
            } footer: {
                Text("Format : « # Name: … », « # Legends », « # Main Deck », puis une ligne par carte comme « 3x 065 Afterparty at Lizzie's ».")
            }
            if let error = library.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Coller une decklist")
        .onAppear(perform: library.clearError)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Annuler") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Importer") { importText() }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    private func importText() {
        guard let draft = library.importDeck(text: text) else { return }
        openedDeck = draft
        dismiss()
    }
}
