import SimCore
import SwiftUI

struct LegendEddieRow: View {
    let player: PlayerView
    let isViewer: Bool
    let metrics: BoardMetrics

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            HStack(spacing: 8) {
                ForEach(player.legends) { legend in
                    LegendSlotView(legend: legend, isViewer: isViewer, width: metrics.legendWidth)
                }
            }
            Spacer(minLength: 4)
            EddiePool(ready: player.eddiesReady, spent: player.eddiesSpent, mana: player.availableMana, isViewer: isViewer)
            if isViewer {
                VStack(alignment: .trailing, spacing: 4) {
                    PileCounter(symbol: "rectangle.stack.fill", value: player.deckCount)
                    PileCounter(symbol: "trash.fill", value: player.trash.count)
                }
                .fixedSize()
            }
        }
        .frame(height: metrics.legendHeight + 8)
    }
}

struct LegendSlotView: View {
    @Environment(MatchModel.self) private var match

    let legend: LegendView
    let isViewer: Bool
    let width: CGFloat

    var body: some View {
        let callActions = isViewer ? match.availableActions.filter { $0.category == .call } : []
        ZStack {
            if let cardId = legend.cardId {
                BoardCard(cardId: cardId, width: width, drag: isViewer && legend.faceUp ? .legend(slot: legend.slot) : nil,
                          zone: isViewer && legend.faceUp ? .myLegend(slot: legend.slot) : nil,
                          menuCategories: isViewer ? [.call, .goSolo, .ability] : [])
                    .saturation(legend.faceUp ? 1 : 0.25)
                    .id(legend.faceUp)
                    .transition(.cardFlip)
            } else {
                CardBack()
                    .frame(width: width)
                    .contextMenu {
                        ForEach(callActions) { action in
                            Button(action.title, systemImage: "crown.fill") { match.choose(action) }
                        }
                    }
                    .transition(.cardFlip)
            }
        }
        .rotationEffect(.degrees(legend.spent ? 90 : 0))
        .scaleEffect(legend.spent ? 0.72 : 1)
        .frame(width: width * 1.2)
        .animation(.snappy, value: legend.spent)
    }
}

struct EddiePool: View {
    let ready: Int
    let spent: Int
    let mana: Int
    let isViewer: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: -6) {
                ForEach(0..<ready, id: \.self) { _ in EddieToken(isReady: true).transition(.token) }
                ForEach(0..<spent, id: \.self) { _ in EddieToken(isReady: false).transition(.token) }
                if ready + spent == 0 {
                    Text("0 €$").font(.pill).foregroundStyle(.secondary).fixedSize()
                }
            }
            Text("\(mana) dispo").font(.badge).foregroundStyle(.secondary).fixedSize()
        }
        .padding(8)
        .modifier(SellDropZone(isActive: isViewer))
    }
}

struct EddieToken: View {
    let isReady: Bool

    var body: some View {
        Text("€$")
            .font(.system(size: 9, weight: .heavy, design: .rounded))
            .foregroundStyle(isReady ? Color.black : Color.secondary)
            .frame(width: 26, height: 26)
            .background(isReady ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(.quaternary), in: .circle)
            .overlay { Circle().strokeBorder(.black.opacity(0.35), lineWidth: 1) }
            .rotationEffect(.degrees(isReady ? 0 : 90))
    }
}

struct SellDropZone: ViewModifier {
    @Environment(CardDragSession.self) private var session

    let isActive: Bool

    func body(content: Content) -> some View {
        let highlight = session.highlight(for: isActive ? .sell : nil)
        content
            .background(highlight.isTargeted ? Color.accentColor.opacity(0.25) : Color.clear, in: .rect(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(highlight.isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
            }
            .overlay(alignment: .top) {
                if highlight.isActive {
                    Text("Vendre").font(.badge).padding(4).background(.tint, in: .capsule).foregroundStyle(.black).offset(y: -10)
                }
            }
            .animation(.snappy, value: highlight)
            .dropTarget(isActive ? .sell : nil)
    }
}
