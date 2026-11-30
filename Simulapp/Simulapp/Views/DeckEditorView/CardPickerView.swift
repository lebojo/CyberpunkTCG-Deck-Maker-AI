import SimCore
import SwiftUI

struct CardPickerView: View {
    @Environment(CardLibrary.self) private var cards
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var color: CardColor?
    @Binding var draft: DeckDraft

    let pool: CardPool

    private var matches: [Int] {
        cards.sortedIds.filter { id in
            let card = cards.data(id)
            guard pool.contains(card.kind) else { return false }
            if let color, card.color != color { return false }
            return query.isEmpty || card.canonicalName.localizedStandardContains(query) || card.rulesText.localizedStandardContains(query)
        }
    }

    var body: some View {
        List(matches, id: \.self) { id in
            CardPickerRow(draft: $draft, cardId: id, pool: pool)
        }
        .searchable(text: $query, prompt: "Nom ou texte")
        .navigationTitle(pool.title)
        .safeAreaInset(edge: .bottom) {
            Text(summary)
                .font(.pill)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.bar, in: .capsule)
                .padding(.bottom, 8)
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("OK") { dismiss() }
            }
            ToolbarItem {
                Picker("Couleur", selection: $color) {
                    Text("Toutes les couleurs").tag(CardColor?.none)
                    ForEach(CardColor.allCases, id: \.self) { Text($0.frenchName).tag(CardColor?.some($0)) }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private var summary: String {
        switch pool {
        case .legends: "Légendes : \(draft.legends.count)/\(DeckDraft.legendCount)"
        case .main: "Main deck : \(draft.mainCount) cartes"
        }
    }
}

struct CardPickerRow: View {
    @Environment(CardLibrary.self) private var cards
    @Binding var draft: DeckDraft

    let cardId: Int
    let pool: CardPool

    private var name: String { cards.name(cardId) }

    var body: some View {
        HStack(spacing: 12) {
            CardArtwork(cardId: cardId).frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body.weight(.semibold)).lineLimit(2)
                Label(details, systemImage: cards.data(cardId).kind.symbol)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            switch pool {
            case .legends: legendToggle
            case .main: quantityControls
            }
        }
    }

    private var details: String {
        let card = cards.data(cardId)
        return [card.color?.frenchName, card.cost.map { "\($0) €$" }].compactMap(\.self).joined(separator: " · ")
    }

    private var legendToggle: some View {
        let isChosen = draft.legends.contains(name)
        return Button(isChosen ? "Retirer" : "Ajouter", systemImage: isChosen ? "checkmark.circle.fill" : "circle") {
            draft.toggleLegend(name)
        }
        .labelStyle(.iconOnly)
        .font(.title2)
        .buttonStyle(.borderless)
        .disabled(!isChosen && !draft.canAddLegend)
    }

    private var quantityControls: some View {
        let quantity = draft.quantity(of: name)
        return HStack(spacing: 10) {
            Button("Retirer", systemImage: "minus.circle") { draft.removeOneMain(name) }
                .disabled(quantity == 0)
            Text("\(quantity)").font(.statNumber).frame(minWidth: 20)
            Button("Ajouter", systemImage: "plus.circle.fill") { draft.addMain(name) }
                .disabled(!draft.canAddCopy(of: name))
        }
        .labelStyle(.iconOnly)
        .font(.title2)
        .buttonStyle(.borderless)
    }
}
