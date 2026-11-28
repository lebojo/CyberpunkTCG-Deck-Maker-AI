import SimCore
import SwiftUI

struct UnitLane: View {
    @Environment(CardDragSession.self) private var session

    let units: [UnitView]
    let isViewer: Bool
    let metrics: BoardMetrics

    var body: some View {
        let highlight = session.highlight(for: isViewer ? .myField : nil)
        GeometryReader { proxy in
            HStack(spacing: 14) {
                ForEach(units) { unit in
                    UnitTile(unit: unit, isViewer: isViewer, width: tileWidth(in: proxy.size.width))
                        .transition(.cardArrival(fromTop: !isViewer))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: metrics.cardHeight + 16, maxHeight: metrics.cardHeight * 1.6)
        .overlay {
            if units.isEmpty && isViewer {
                Text("Glissez une carte de votre main ici pour la jouer")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .background {
            LaneBackground(highlight: highlight)
        }
        .animation(.snappy, value: highlight)
        .dropTarget(isViewer ? .myField : nil)
    }

    private func tileWidth(in width: CGFloat) -> CGFloat {
        let count = CGFloat(max(units.count, 1))
        let fitting = (width - 24 - 14 * (count - 1)) / count - 8
        return max(24, min(metrics.unitWidth, fitting))
    }
}

struct LaneBackground: View {
    let highlight: DropHighlight

    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(fill)
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(stroke, style: StrokeStyle(lineWidth: highlight.isActive ? 2 : 1, dash: highlight == .available ? [6, 4] : []))
            }
    }

    private var fill: Color {
        switch highlight {
        case .targeted: Color.accentColor.opacity(0.18)
        case .available: Color.accentColor.opacity(0.06)
        case .none: Color.black.opacity(0.12)
        }
    }

    private var stroke: AnyShapeStyle {
        highlight.isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.white.opacity(0.06))
    }
}

struct UnitTile: View {
    @State private var lunges = 0

    let unit: UnitView
    let isViewer: Bool
    let width: CGFloat

    var body: some View {
        VStack(spacing: 4) {
            BoardCard(cardId: unit.cardId, width: width,
                      drag: isViewer ? .unit(uid: unit.uid) : nil,
                      zone: isViewer ? .myUnit(uid: unit.uid) : .rivalUnit(uid: unit.uid),
                      menuCategories: isViewer ? [.attack, .ability] : [])
                .overlay(alignment: .bottomTrailing) { PowerBadge(power: unit.power) }
                .overlay(alignment: .topLeading) { UnitStatusBadges(unit: unit) }
                .overlay(alignment: .bottomLeading) { GearStack(gears: unit.gears) }
                .rotationEffect(.degrees(unit.spent ? 12 : 0))
                .opacity(unit.spent ? 0.7 : 1)
                .animation(.snappy, value: unit.spent)
                .keyframeAnimator(initialValue: CGFloat.zero, trigger: lunges) { content, offset in
                    content.offset(y: offset)
                } keyframes: { _ in
                    KeyframeTrack {
                        SpringKeyframe(isViewer ? -28 : 28, duration: 0.14)
                        SpringKeyframe(0, duration: 0.35, spring: .bouncy)
                    }
                }
        }
        .frame(width: width + 8)
        .onChange(of: unit.spent) { _, spent in
            if spent { lunges += 1 }
        }
    }
}
