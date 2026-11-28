import SimCore
import SwiftUI

struct HandFan: View {
    let hand: [Int]
    let metrics: HandMetrics

    var body: some View {
        GeometryReader { proxy in
            let count = max(hand.count, 1)
            let available = proxy.size.width - metrics.cardWidth
            let step = min(metrics.cardWidth * 0.9, available / CGFloat(max(count - 1, 1)))
            ZStack(alignment: .bottomLeading) {
                ForEach(Array(hand.occurrences.enumerated()), id: \.element) { index, slot in
                    HandCard(cardId: slot.element, width: metrics.cardWidth, angle: angle(index, count: count))
                        .transition(.handCard)
                        .offset(x: CGFloat(index) * step + max(0, (available - step * CGFloat(count - 1)) / 2),
                                y: abs(Double(index) - Double(count - 1) / 2) * 4)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottomLeading)
        }
        .frame(height: metrics.visibleHeight)
        .clipped()
    }

    private func angle(_ index: Int, count: Int) -> Double {
        guard count > 1 else { return 0 }
        return (Double(index) - Double(count - 1) / 2) * min(4, 24 / Double(count))
    }
}

struct HandCard: View {
    @State private var isHovered = false

    let cardId: Int
    let width: CGFloat
    let angle: Double

    var body: some View {
        BoardCard(cardId: cardId, width: width, drag: .hand(cardId: cardId), zone: nil, menuCategories: [.play, .ability, .sell])
            .rotationEffect(.degrees(isHovered ? 0 : angle), anchor: .bottom)
            .offset(y: isHovered ? -18 : 0)
            .zIndex(isHovered ? 1 : 0)
            .onHover { isHovered = $0 }
            .animation(.snappy, value: isHovered)
    }
}
