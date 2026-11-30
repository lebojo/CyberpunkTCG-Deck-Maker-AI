import SwiftUI

struct DeckLegendsSection: View {
    @Binding var draft: DeckDraft
    @Binding var pool: CardPool?

    var body: some View {
        Section {
            ForEach(draft.legends, id: \.self) { name in
                DeckCardName(name: name)
            }
            .onDelete { draft.legends.remove(atOffsets: $0) }
            Button("Ajouter une Légende", systemImage: "crown") { pool = .legends }
                .disabled(!draft.canAddLegend)
        } header: {
            Text("Légendes · \(draft.legends.count)/\(DeckDraft.legendCount)")
        }
    }
}

struct DeckMainSection: View {
    @Binding var draft: DeckDraft
    @Binding var pool: CardPool?

    var body: some View {
        Section {
            ForEach($draft.main) { $line in
                DeckCardLineRow(line: $line)
            }
            .onDelete { draft.main.remove(atOffsets: $0) }
            Button("Ajouter des cartes", systemImage: "plus.rectangle.on.rectangle") { pool = .main }
        } header: {
            Text("Main deck · \(draft.mainCount) cartes (\(DeckDraft.mainRange.lowerBound)–\(DeckDraft.mainRange.upperBound))")
        } footer: {
            Text("Balayer pour retirer une carte.")
        }
    }
}

struct DeckCardLineRow: View {
    @Binding var line: DeckCardLine

    var body: some View {
        HStack {
            Text("\(line.quantity)×").font(.statNumber).frame(minWidth: 32, alignment: .leading)
            DeckCardName(name: line.name)
            Spacer()
            Stepper("Quantité", value: $line.quantity, in: 1...max(DeckDraft.maxCopies, line.quantity))
                .labelsHidden()
        }
    }
}

struct DeckCardName: View {
    @Environment(CardLibrary.self) private var cards

    let name: String

    var body: some View {
        if let id = cards.id(named: name) {
            CardNameButton(cardId: id)
        } else {
            Label("\(name) (inconnue)", systemImage: "questionmark.diamond.fill").foregroundStyle(.red)
        }
    }
}
