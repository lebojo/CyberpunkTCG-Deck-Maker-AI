import SimCore
import SwiftUI

struct MatchBoardView: View {
    @Environment(MatchModel.self) private var match
    @State private var isLogPresented = false
    @State private var dragSession = CardDragSession()

    var body: some View {
        GeometryReader { proxy in
            let hand = HandMetrics(size: proxy.size)
            ZStack {
                TableBackground()
                if let snapshot = match.snapshot {
                    BoardArea(snapshot: snapshot)
                        .safeAreaInset(edge: .bottom, spacing: 4) {
                            PlayerHandArea(hand: snapshot.me.hand, metrics: hand)
                        }
                        .frame(maxWidth: 1200)
                        .frame(maxWidth: .infinity)
                    DecisionOverlay(snapshot: snapshot, handWidth: hand.cardWidth)
                    if snapshot.isOver {
                        GameOverCard(snapshot: snapshot)
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                    DragPreview()
                } else {
                    ProgressView("Mélange des decks…")
                }
            }
            .coordinateSpace(.table)
            .animation(.spring(duration: 0.45, bounce: 0.3), value: match.snapshot?.log.count)
            .animation(.snappy, value: match.isWaitingForAI)
            .animation(.bouncy, value: match.snapshot?.isOver)
        }
        .environment(dragSession)
        .toolbar {
            ToolbarItemGroup {
                Button("Journal", systemImage: "text.alignleft") { isLogPresented = true }
                Button(match.isPlaying ? "Abandonner" : "Nouvelle partie", systemImage: match.isPlaying ? "flag.fill" : "arrow.counterclockwise") {
                    match.quit()
                    match.reset()
                }
            }
        }
        .sheet(isPresented: $isLogPresented) {
            LogSheet()
        }
    }
}

struct BoardMetrics {
    let size: CGSize

    var unitWidth: CGFloat { min(128, size.width * 0.19, max(36, (size.height - 290) / 4.9)) }
    var legendWidth: CGFloat { unitWidth * 0.74 }
    var cardHeight: CGFloat { unitWidth / CardArtwork.aspectRatio }
    var legendHeight: CGFloat { legendWidth / CardArtwork.aspectRatio }
}

struct HandMetrics {
    let size: CGSize

    var cardWidth: CGFloat { min(150, max(56, min(size.height * 0.11, size.width * 0.24))) }
    var visibleHeight: CGFloat { cardWidth / CardArtwork.aspectRatio * 0.82 }
}

struct TableBackground: View {
    var body: some View {
        RadialGradient(colors: [.tableTop, .tableEdge], center: .center, startRadius: 40, endRadius: 900)
            .overlay {
                RadialGradient(colors: [Color.accentColor.opacity(0.10), .clear], center: .center, startRadius: 0, endRadius: 380)
            }
            .ignoresSafeArea()
    }
}

struct BoardArea: View {
    let snapshot: GameSnapshot

    var body: some View {
        GeometryReader { proxy in
            TableLayout(snapshot: snapshot, metrics: BoardMetrics(size: proxy.size))
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

struct TableLayout: View {
    let snapshot: GameSnapshot
    let metrics: BoardMetrics

    var body: some View {
        VStack(spacing: 6) {
            RivalHeader(player: snapshot.rival, metrics: metrics)
            LegendEddieRow(player: snapshot.rival, isViewer: false, metrics: metrics)
            UnitLane(units: snapshot.rival.field, isViewer: false, metrics: metrics)
            DiceBand(snapshot: snapshot)
            UnitLane(units: snapshot.me.field, isViewer: true, metrics: metrics)
            LegendEddieRow(player: snapshot.me, isViewer: true, metrics: metrics)
        }
        .padding(.horizontal, 10)
        .padding(.top, 4)
        .sensoryFeedback(trigger: snapshot.me.gigs.count) { old, new in
            new > old ? .success : .warning
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: snapshot.me.field.count)
        .sensoryFeedback(.impact(weight: .light), trigger: snapshot.rival.field.count)
    }
}

struct PlayerHandArea: View {
    let hand: [Int]
    let metrics: HandMetrics

    var body: some View {
        VStack(spacing: 4) {
            ActionBar()
                .padding(.horizontal, 10)
                .zIndex(1)
            HandFan(hand: hand, metrics: metrics)
                .zIndex(2)
        }
    }
}

struct DragPreview: View {
    @Environment(CardDragSession.self) private var session

    var body: some View {
        if let card = session.dragged {
            CardArtwork(cardId: card.cardId)
                .frame(width: card.width * 1.1)
                .shadow(color: .black.opacity(0.6), radius: 16, y: 10)
                .rotationEffect(.degrees(session.hoveredZone == nil ? -4 : 0))
                .scaleEffect(session.hoveredZone == nil ? 1 : 1.12)
                .animation(.snappy, value: session.hoveredZone)
                .position(x: session.location.x, y: session.location.y - card.width * 0.45)
                .allowsHitTesting(false)
        }
    }
}
