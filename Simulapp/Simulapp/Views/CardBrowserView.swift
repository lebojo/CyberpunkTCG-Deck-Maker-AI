import SimCore
import SwiftUI

struct CardBrowserView: View {
    @Environment(CardLibrary.self) private var cards
    @Environment(CardSelection.self) private var selection
    @State private var query = ""
    @State private var color: CardColor?
    @State private var kind: CardKind?

    private var matches: [Int] {
        cards.sortedIds.filter { id in
            let card = cards.data(id)
            if let color, card.color != color { return false }
            if let kind, card.kind != kind { return false }
            return query.isEmpty || card.canonicalName.localizedStandardContains(query) || card.rulesText.localizedStandardContains(query)
        }
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100, maximum: 170), spacing: 12)], spacing: 12) {
                ForEach(matches, id: \.self) { id in
                    CardArtwork(cardId: id).onTapGesture { selection.inspect(id) }
                }
            }
            .padding()
        }
        .searchable(text: $query, prompt: "Nom ou texte")
        .navigationTitle("Cartes")
        .toolbar {
            ToolbarItem {
                Menu {
                    Picker("Couleur", selection: $color) {
                        Text("Toutes les couleurs").tag(CardColor?.none)
                        ForEach(CardColor.allCases, id: \.self) { Text($0.frenchName).tag(CardColor?.some($0)) }
                    }
                    Picker("Type", selection: $kind) {
                        Text("Tous les types").tag(CardKind?.none)
                        ForEach(CardKind.allCases, id: \.self) { Label($0.frenchName, systemImage: $0.symbol).tag(CardKind?.some($0)) }
                    }
                } label: {
                    Label("Filtres", systemImage: color == nil && kind == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                }
            }
        }
    }
}
