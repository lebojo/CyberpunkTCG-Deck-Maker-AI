import SimCore
import SwiftUI

struct CardArtwork: View {
    static let aspectRatio: CGFloat = 63 / 88

    @Environment(CardLibrary.self) private var cards
    @State private var image: CGImage?

    let cardId: Int

    var body: some View {
        ZStack {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                CardPlaceholder(card: cards.data(cardId))
            }
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 8))
        .task(id: cardId) {
            image = try? await cards.images.image(for: cards.data(cardId))
        }
    }
}

struct CardPlaceholder: View {
    let card: CardData

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color.card(card.color), Color.card(card.color).opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 4) {
                HStack {
                    if let cost = card.cost {
                        Text(String(cost)).font(.badge).padding(5).background(.black.opacity(0.4), in: .circle)
                    }
                    Spacer()
                    Image(systemName: card.kind.symbol).font(.caption2)
                }
                Spacer()
                Text(card.name)
                    .font(.tileName)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
                Spacer()
                if card.power > 0 {
                    HStack {
                        Spacer()
                        Text(String(card.power)).font(.badge)
                    }
                }
            }
            .padding(6)
            .foregroundStyle(.white)
        }
    }
}

struct CardBack: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(LinearGradient(colors: [Color.accentColor.opacity(0.9), .black], startPoint: .top, endPoint: .bottom))
            .overlay {
                Image(systemName: "eye.slash.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 8).strokeBorder(.white.opacity(0.25), lineWidth: 1)
            }
            .aspectRatio(CardArtwork.aspectRatio, contentMode: .fit)
    }
}
