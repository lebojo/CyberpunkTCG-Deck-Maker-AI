import Foundation

public enum SiteBridgeError: Error, CustomStringConvertible {
    case invalidDeck(String)

    public var description: String {
        switch self {
        case .invalidDeck(let detail): return "Deck invalide : \(detail)"
        }
    }
}

public enum SiteBridge {
    public static func respond(to input: Data, catalog: CardCatalog) throws -> Data {
        let request = try JSONDecoder().decode(SiteRequest.self, from: input)
        let response = try decide(request, catalog: catalog)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(response)
    }

    public static func decide(_ request: SiteRequest, catalog: CardCatalog) throws -> SiteResponse {
        let ourDeck = try DeckList.load(path: request.deck, catalog: catalog)
        guard ourDeck.problems.isEmpty else { throw SiteBridgeError.invalidDeck(ourDeck.problems.joined(separator: "; ")) }
        let resolver = SiteCardResolver(catalog: catalog)
        let rivalCards = request.state.rival?.allCards.filter { !$0.isHidden } ?? []
        let seen = resolver.ids(of: rivalCards)
        let directory = request.decksDirectory ?? SiteOpponentDeck.decksDirectory(near: request.deck)
        let opponent = SiteOpponentDeck(catalog: catalog).choose(seen: seen, explicitPath: request.opponentDeck, directory: directory, fallback: ourDeck)
        let depth = min(max(request.depth ?? SearchConfig.defaultDepth, SearchConfig.depthRange.lowerBound), SearchConfig.depthRange.upperBound)
        let seed = request.seed ?? UInt64.random(in: 0...UInt64.max)
        let build = SiteGameBuilder(catalog: catalog).build(state: request.state, ourDeck: ourDeck, rivalDeck: opponent.deck, policy: Policy(depth: depth, tweaks: request.tweaks.flatMap(AITweaks.parse) ?? .standard), seed: seed)
        var decider = SiteDecider(game: build.game, state: request.state, index: build.index, resolver: resolver, memo: request.memo, quickReactions: request.quickReactions ?? false)
        var response = decider.decide()
        if let action = response.action, let me = request.state.me {
            let ids = build.index.legendSiteIds[SiteGameBuilder.me]
            let costs = Dictionary(ids.indices.map { (ids[$0], build.game.legendSpendCost(SiteGameBuilder.me, $0)) }, uniquingKeysWith: { first, _ in first })
            response.action = SitePayment(player: me, legendCosts: costs).completing(action)
        }
        if build.game.policies[SiteGameBuilder.me].tweaks.contains(.learnedValue), let probability = build.game.learnedWinProbability(SiteGameBuilder.me) {
            response.value = (probability * 1000).rounded() / 1000
        }
        let notes = ([opponent.origin] + build.notes).joined(separator: " · ")
        response.reason += " (" + notes + ")"
        return response
    }
}
