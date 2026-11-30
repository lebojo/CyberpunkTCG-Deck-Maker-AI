import SimCore
import SwiftUI

struct DeckEditorView: View {
    @Environment(DeckLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var draft: DeckDraft
    @State private var pool: CardPool?

    let original: DeckDraft

    init(original: DeckDraft) {
        self.original = original
        _draft = State(initialValue: original)
    }

    private var needsSaving: Bool {
        draft != original || library.entry(original.id) == nil
    }

    var body: some View {
        Form {
            if let error = library.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
            }
            DeckInfoSection(draft: $draft)
            DeckProblemsSection(problems: library.deck(for: draft).problems)
            DeckLegendsSection(draft: $draft, pool: $pool)
            DeckMainSection(draft: $draft, pool: $pool)
        }
        .formStyle(.grouped)
        .navigationTitle(draft.hasName ? draft.name : "Sans nom")
        .navigationBarBackButtonHidden(needsSaving)
        .onAppear(perform: library.clearError)
        .toolbar {
            if needsSaving {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        if library.saveEdits(draft) { dismiss() }
                    }
                    .disabled(!draft.hasName)
                }
            }
            ToolbarItem {
                ShareLink(item: library.file(for: draft), preview: SharePreview(draft.name)) {
                    Label("Exporter", systemImage: "square.and.arrow.up")
                }
            }
        }
        .sheet(item: $pool) { pool in
            NavigationStack {
                CardPickerView(draft: $draft, pool: pool)
            }
            .sheetFrame()
        }
    }
}
