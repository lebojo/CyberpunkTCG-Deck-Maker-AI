public struct GameSnapshot: Sendable {
    public let viewer: Int
    public let turn: Int
    public let active: Int
    public let overtime: Bool
    public let outcome: Outcome
    public let players: [PlayerView]
    public let log: [String]

    public var isOver: Bool {
        if case .ongoing = outcome { return false }
        return true
    }

    public var round: Int { (turn + 1) / 2 }

    public var me: PlayerView { players[viewer] }
    public var rival: PlayerView { players[1 - viewer] }
}

public struct PlayerView: Sendable {
    public let side: Int
    public let hand: [Int]
    public let handCount: Int
    public let revealedHand: [Int]
    public let deckCount: Int
    public let trash: [Int]
    public let eddiesReady: Int
    public let eddiesSpent: Int
    public let availableMana: Int
    public let legends: [LegendView]
    public let field: [UnitView]
    public let gigs: [Gig]
    public let fixer: [Int]
    public let mulliganed: Bool
}

public struct LegendView: Sendable, Identifiable {
    public let slot: Int
    public let cardId: Int?
    public let faceUp: Bool
    public let spent: Bool
    public let gears: [Int]

    public var id: Int { slot }
}

public struct UnitView: Sendable, Identifiable {
    public let uid: Int
    public let cardId: Int
    public let power: Int
    public let spent: Bool
    public let lagging: Bool
    public let isLegend: Bool
    public let isBlocker: Bool
    public let gears: [Int]

    public var id: Int { uid }
}

extension Game {
    func ownerKnowsLegend(_ p: Int, slot: Int) -> Bool {
        let legend = players[p].legends[slot]
        if legend.faceUp || legend.known { return true }
        return players[p].legends.filter { !$0.faceUp }.count == 1
    }

    func snapshot(for viewer: Int) -> GameSnapshot {
        GameSnapshot(viewer: viewer, turn: turn, active: active, overtime: overtime, outcome: outcome,
                     players: (0..<players.count).map { playerView($0, viewer: viewer) }, log: traceLines)
    }

    func playerView(_ p: Int, viewer: Int) -> PlayerView {
        let player = players[p]
        let visible = p == viewer
        return PlayerView(
            side: p,
            hand: visible ? player.hand : [],
            handCount: player.hand.count,
            revealedHand: visible ? [] : knownHandCards(of: p),
            deckCount: player.deck.count,
            trash: player.trash,
            eddiesReady: player.eddiesReady,
            eddiesSpent: player.eddiesSpent,
            availableMana: availableMana(p),
            legends: player.legends.enumerated().map { slot, legend in
                LegendView(slot: slot, cardId: legend.faceUp || (visible && ownerKnowsLegend(p, slot: slot)) ? legend.cardId : nil,
                           faceUp: legend.faceUp, spent: legend.spent, gears: legend.gears)
            },
            field: player.field.map { unit in
                UnitView(uid: unit.uid, cardId: unit.cardId, power: power(p, unit, attacking: false), spent: unit.spent, lagging: unit.lagging,
                         isLegend: unit.isLegend, isBlocker: isBlocker(p, unit), gears: unit.gears)
            },
            gigs: player.gigs,
            fixer: player.fixer,
            mulliganed: player.mulliganed
        )
    }
}
