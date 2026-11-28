import SimCore
import SwiftUI

struct RivalHeader: View {
    @Environment(MatchModel.self) private var match

    let player: PlayerView
    let metrics: BoardMetrics

    var body: some View {
        HStack(spacing: 10) {
            Label("IA", systemImage: "cpu.fill").font(.zoneTitle)
            Text(match.deckNames.last ?? "").font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer()
            CardBackFan(count: player.handCount, width: metrics.legendWidth * 0.45)
            PileCounter(symbol: "rectangle.stack.fill", value: player.deckCount)
            PileCounter(symbol: "trash.fill", value: player.trash.count)
        }
        .frame(height: 30)
    }
}

struct CardBackFan: View {
    let count: Int
    let width: CGFloat

    var body: some View {
        HStack(spacing: -width * 0.65) {
            ForEach(0..<min(count, 10), id: \.self) { _ in
                CardBack().frame(width: width)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Text("\(count)").font(.badge).padding(4).background(.ultraThinMaterial, in: .circle).offset(x: 8, y: 4)
        }
    }
}

struct PileCounter: View {
    let symbol: String
    let value: Int

    var body: some View {
        Label("\(value)", systemImage: symbol)
            .font(.pill)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial, in: .capsule)
    }
}
