import SimCore
import SwiftUI

struct CheckupCardsPanel: View {
    let cards: [DeckCheckup.Card]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PanelTitle(title: "Cartes", symbol: "rectangle.stack.fill")
            Text("Écart = win rate quand la carte est parmi les 10 premières cartes piochées − quand elle n'y est pas. Jouée / vendue / bloquée : part des parties où elle est piochée. En orange : vendue ou bloquée dans au moins \(Int(DeckCheckup.Card.attentionRate * 100)) % de ces parties.")
                .font(.caption)
                .foregroundStyle(.secondary)
            ScrollView(.horizontal) {
                Grid(alignment: .trailing, horizontalSpacing: 14, verticalSpacing: 6) {
                    GridRow {
                        Text("Carte").gridColumnAlignment(.leading)
                        Text("Ex.")
                        Text("Piochée")
                        Text("Écart (10 premières cartes)")
                        Text("Jouée")
                        Text("Vendue")
                        Text("Bloquée")
                    }
                    .font(.caption.bold())
                    ForEach(cards) { card in
                        GridRow {
                            HStack(spacing: 4) {
                                CardNameButton(cardId: card.id)
                                if card.needsAttention {
                                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                                }
                            }
                            Text(String(card.copies))
                            Text(card.drawnRate.percentText)
                            DeltaText(delta: card.delta)
                            Text(card.playedRate.percentText)
                            Text(card.soldRate.percentText)
                                .foregroundStyle(card.isOftenSold ? Color.orange : Color.primary)
                                .fontWeight(card.isOftenSold ? .bold : .regular)
                            Text(card.stuckRate.percentText)
                                .foregroundStyle(card.isOftenStuck ? Color.orange : Color.primary)
                                .fontWeight(card.isOftenStuck ? .bold : .regular)
                        }
                        .font(.caption)
                        .monospacedDigit()
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .panel()
    }
}
