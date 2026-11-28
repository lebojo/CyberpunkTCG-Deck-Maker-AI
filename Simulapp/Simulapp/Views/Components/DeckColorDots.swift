import SimCore
import SwiftUI

struct DeckColorDots: View {
    @Environment(CardLibrary.self) private var cards

    let deck: DeckList

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(deck.legends.enumerated()), id: \.offset) { _, id in
                Circle()
                    .fill(Color.card(cards.data(id).color))
                    .frame(width: 10, height: 10)
            }
        }
    }
}
