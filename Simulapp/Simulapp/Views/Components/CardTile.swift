import SimCore
import SwiftUI

struct CardTile: View {
    @Environment(CardSelection.self) private var selection

    let cardId: Int
    var width: CGFloat = 92

    var body: some View {
        Button {
            selection.inspect(cardId)
        } label: {
            CardArtwork(cardId: cardId)
                .frame(width: width)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct CardNameButton: View {
    @Environment(CardLibrary.self) private var cards
    @Environment(CardSelection.self) private var selection

    let cardId: Int

    var body: some View {
        Button {
            selection.inspect(cardId)
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.card(cards.data(cardId).color))
                    .frame(width: 8, height: 8)
                Text(cards.name(cardId)).lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}
