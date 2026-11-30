import SwiftUI

struct DeckInfoSection: View {
    @Binding var draft: DeckDraft

    private var sources: [DeckSource] {
        DeckSource.known + (draft.source.isCustom ? [draft.source] : [])
    }

    var body: some View {
        Section {
            TextField("Nom", text: $draft.name)
            TextField("Dossier", text: $draft.group)
            Picker("Source", selection: $draft.source) {
                ForEach(sources) { Text($0.title).tag($0) }
            }
        } header: {
            Text("Deck")
        } footer: {
            Text("Les decks avec une source, sauf « Final », font partie du gauntlet.")
        }
    }
}

struct DeckProblemsSection: View {
    let problems: [String]

    var body: some View {
        Section {
            if problems.isEmpty {
                Label("Deck valide", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
            } else {
                ForEach(Array(problems.enumerated()), id: \.offset) { _, problem in
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                }
            }
        }
    }
}
