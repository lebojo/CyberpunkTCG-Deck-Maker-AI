import SimCore
import SwiftUI

struct BoardCard: View {
    @Environment(MatchModel.self) private var match
    @Environment(CardSelection.self) private var selection
    @Environment(CardDragSession.self) private var session
    @GestureState private var isPressed = false

    let cardId: Int
    let width: CGFloat
    let drag: BoardDrag?
    let zone: DropZone?
    let menuCategories: Set<PlayerAction.Category>

    var body: some View {
        let actions = menuCategories.isEmpty ? [] : match.actions(for: cardId, in: menuCategories)
        let isPlayable = drag.map(match.canDrag) ?? false
        let highlight = session.highlight(for: zone)
        CardArtwork(cardId: cardId)
            .frame(width: width)
            .shadow(color: isPlayable ? Color.accentColor.opacity(0.8) : .black.opacity(0.45), radius: isPlayable ? 9 : 4, y: 2)
            .overlay {
                CardHighlightBorder(highlight: highlight, isHostile: zone?.isHostile ?? false, isPlayable: isPlayable)
            }
            .scaleEffect(highlight.isTargeted ? 1.08 : 1)
            .opacity(session.isDragging(drag) ? 0.3 : 1)
            .animation(.snappy, value: highlight)
            .dropTarget(zone)
            .onTapGesture { selection.inspect(cardId, actions: menuCategories) }
            .gesture(dragGesture, including: drag == nil ? .subviews : .all)
            .onChange(of: isPressed) { _, pressed in
                if !pressed { session.cancel() }
            }
            .contextMenu {
                ForEach(actions) { action in
                    Button(action.title, systemImage: action.category.symbol) { match.choose(action) }
                }
                Button("Inspecter", systemImage: "info.circle") { selection.inspect(cardId, actions: menuCategories) }
            }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .table)
            .updating($isPressed) { _, state, _ in state = true }
            .onChanged { value in
                guard let drag else { return }
                if session.dragged == nil {
                    session.begin(DraggedCard(drag: drag, cardId: cardId, width: width),
                                  validZones: match.validZones(for: drag, among: session.registeredZones))
                }
                session.move(to: value.location)
            }
            .onEnded { _ in
                guard let drag, let target = session.finish() else { return }
                match.drop(drag, on: target)
            }
    }
}

struct CardHighlightBorder: View {
    let highlight: DropHighlight
    let isHostile: Bool
    let isPlayable: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(style, lineWidth: highlight.isTargeted ? 3 : 2)
    }

    private var style: AnyShapeStyle {
        switch highlight {
        case .targeted: isHostile ? AnyShapeStyle(Color.red) : AnyShapeStyle(.tint)
        case .available: isHostile ? AnyShapeStyle(Color.red.opacity(0.6)) : AnyShapeStyle(.tint.opacity(0.6))
        case .none: isPlayable ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear)
        }
    }
}

struct PowerBadge: View {
    let power: Int

    var body: some View {
        Text(String(power))
            .font(.badge)
            .contentTransition(.numericText(value: Double(power)))
            .foregroundStyle(.black)
            .frame(width: 24, height: 24)
            .background(Color.accentColor, in: .circle)
            .overlay { Circle().strokeBorder(.black.opacity(0.3), lineWidth: 1) }
            .offset(x: 6, y: 6)
    }
}

struct UnitStatusBadges: View {
    let unit: UnitView

    var body: some View {
        HStack(spacing: 2) {
            if unit.isBlocker { StatusIcon(symbol: "shield.fill") }
            if unit.lagging { StatusIcon(symbol: "tortoise.fill") }
            if unit.spent { StatusIcon(symbol: "moon.zzz.fill") }
        }
        .offset(x: -4, y: -4)
    }
}

struct StatusIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 10, weight: .bold))
            .frame(width: 20, height: 20)
            .background(.ultraThinMaterial, in: .circle)
    }
}

struct GearStack: View {
    let gears: [Int]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(gears.enumerated()), id: \.offset) { _, gear in
                GearCapsule(cardId: gear)
            }
        }
        .padding(4)
    }
}

struct GearCapsule: View {
    @Environment(CardLibrary.self) private var cards
    @Environment(CardSelection.self) private var selection

    let cardId: Int

    var body: some View {
        Button {
            selection.inspect(cardId)
        } label: {
            Label(cards.data(cardId).name, systemImage: "wrench.and.screwdriver.fill")
                .font(.system(size: 8, weight: .bold, design: .rounded))
                .lineLimit(1)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(.ultraThickMaterial, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

extension PlayerAction.Category {
    var title: String {
        switch self {
        case .play: "Jouer"
        case .sell: "Vendre"
        case .call: "Appeler"
        case .ability: "Capacités"
        case .goSolo: "Go Solo"
        case .attack: "Attaquer"
        case .endTurn: "Finir le tour"
        }
    }

    var symbol: String {
        switch self {
        case .play: "rectangle.portrait.and.arrow.forward"
        case .sell: "eurosign.arrow.circlepath"
        case .call: "crown.fill"
        case .ability: "sparkles"
        case .goSolo: "figure.run"
        case .attack: "bolt.horizontal.fill"
        case .endTurn: "checkmark.circle.fill"
        }
    }
}
