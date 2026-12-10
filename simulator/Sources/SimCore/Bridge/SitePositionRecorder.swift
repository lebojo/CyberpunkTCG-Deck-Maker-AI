import Foundation

public enum SitePositionRecorder {
    public struct Row: Sendable {
        public var data: Data
        public var predicted: Double?
        public var heuristic: Double
    }

    public static func row(request: Data, game gameIndex: Int, label: Float, catalog: CardCatalog) -> Row? {
        guard let decoded = try? JSONDecoder().decode(SiteRequest.self, from: request) else { return nil }
        guard let ourDeck = try? DeckList.load(path: decoded.deck, catalog: catalog), ourDeck.problems.isEmpty else { return nil }
        guard let state = Optional(decoded.state), state.game?.winnerId == nil, state.game != nil else { return nil }
        let resolver = SiteCardResolver(catalog: catalog)
        let rivalCards = state.rival?.allCards.filter { !$0.isHidden } ?? []
        let directory = decoded.decksDirectory ?? SiteOpponentDeck.decksDirectory(near: decoded.deck)
        let opponent = SiteOpponentDeck(catalog: catalog).choose(seen: resolver.ids(of: rivalCards), explicitPath: nil, directory: directory, fallback: ourDeck)
        let build = SiteGameBuilder(catalog: catalog).build(state: state, ourDeck: ourDeck, rivalDeck: opponent.deck, policy: Policy(depth: 1), seed: UInt64(gameIndex))
        let game = build.game
        let snapshot = game.valueSnapshot(for: SiteGameBuilder.me)
        var rows = Data()
        PositionRecorder.append(&rows, UInt32(truncatingIfNeeded: gameIndex))
        PositionRecorder.append(&rows, label.bitPattern)
        PositionRecorder.append(&rows, UInt16(0))
        PositionRecorder.append(&rows, UInt16(0))
        let heuristic = Float(game.evaluate(SiteGameBuilder.me))
        PositionRecorder.append(&rows, heuristic.bitPattern)
        for value in snapshot.dense { PositionRecorder.append(&rows, value.bitPattern) }
        for slot in 0..<ValueEncoding.cardSlots {
            PositionRecorder.append(&rows, slot < snapshot.cards.count ? UInt16(snapshot.cards[slot]) : UInt16.max)
        }
        let predicted = PositionRecorder.predict(dense: snapshot.dense, cards: snapshot.cards.map { UInt16($0) }, catalogSize: catalog.count)
        return Row(data: rows, predicted: predicted, heuristic: Double(heuristic))
    }
}
