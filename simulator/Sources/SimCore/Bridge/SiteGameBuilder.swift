struct SiteIndex: Sendable {
    var unitSiteId: [Int: String] = [:]
    var unitOwner: [String: Int] = [:]
    var unitUid: [String: Int] = [:]
    var legendSiteIds: [[String]] = [[], []]
    var gigSiteIds: [[String]] = [[], []]

    func side(ofUnit siteId: String) -> Int? { unitOwner[siteId] }
}

struct SiteBuild {
    var game: Game
    var index: SiteIndex
    var notes: [String]
}

struct SiteGameBuilder {
    static let me = 0
    static let rival = 1

    let catalog: CardCatalog
    let resolver: SiteCardResolver

    init(catalog: CardCatalog) {
        self.catalog = catalog
        resolver = SiteCardResolver(catalog: catalog)
    }

    func build(state: SiteState, ourDeck: DeckList, rivalDeck: DeckList, policy: Policy, seed: UInt64) -> SiteBuild {
        let ours = state.me ?? SitePlayer(id: state.seat.playerId)
        let theirs = state.rival ?? SitePlayer(id: "rival")
        var notes: [String] = []
        let unknown = resolver.unknownNames(in: ours.allCards + theirs.allCards)
        if !unknown.isEmpty { notes.append("cartes inconnues ignorées : " + unknown.joined(separator: ", ")) }
        var game = Game(scenarioWith: catalog, legends: [ourDeck.legends, rivalDeck.legends], decks: [[], []], seed: seed, active: state.isOurTurn ? Self.me : Self.rival)
        game.policies = SidePair(policy, policy)
        game.turn = max(1, state.game?.turnNumber ?? 1)
        game.overtime = state.game?.overtime ?? false
        var index = SiteIndex()
        fill(&game, side: Self.me, from: ours, deck: ourDeck, hiddenHand: false, active: state.isOurTurn, index: &index)
        fill(&game, side: Self.rival, from: theirs, deck: rivalDeck, hiddenHand: true, active: !state.isOurTurn, index: &index)
        if state.isOurTurn {
            for siteId in state.requiredAttackerIds {
                guard let uid = index.unitUid[siteId], let position = game.unitIndex(Self.me, uid) else { continue }
                game.players[Self.me].field[position].mustAttackOnTurn = game.turn
            }
        }
        return SiteBuild(game: game, index: index, notes: notes)
    }

    func fill(_ game: inout Game, side: Int, from site: SitePlayer, deck: DeckList, hiddenHand: Bool, active: Bool, index: inout SiteIndex) {
        var player = game.players[side]
        player.legends = legends(site.legends ?? [], deck: deck, side: side, index: &index)
        player.field = []
        for card in site.field ?? [] {
            guard let id = resolver.id(of: card) else { continue }
            let uid = game.takeUid()
            var unit = FieldUnit(uid: uid, cardId: id, isLegend: catalog.data[id].kind == .legend)
            unit.spent = !card.isReady
            unit.lagging = active && card.isReady && card.canDeclareAttackThisTurn == false
            unit.gears = resolver.ids(of: card.attachments)
            player.field.append(unit)
            index.unitSiteId[uid] = card.id
            index.unitOwner[card.id] = side
            index.unitUid[card.id] = uid
        }
        player.trash = resolver.ids(of: site.trash)
        player.gigs = (site.gigDice ?? []).map { Gig(sides: $0.sides, value: $0.value ?? 1) }
        index.gigSiteIds[side] = (site.gigDice ?? []).map(\.id)
        player.fixer = (site.dicePool ?? []).filter { $0.available != false }.map(\.sides)
        let eddies = site.eddies ?? []
        player.eddiesReady = eddies.filter(\.isReady).count
        player.eddiesSpent = eddies.count - player.eddiesReady
        player.flags.sold = site.soldCardThisTurn ?? false
        player.flags.called = site.calledLegendThisTurn ?? false
        player.mulliganed = site.hasMulliganed ?? false
        player.wantsMinGigs = deck.main.filter { catalog.stats[$0].mentionsMinGig }.count >= 6
        let seenHand = hiddenHand ? [] : resolver.ids(of: site.hand)
        var pool = remaining(deck.main, minus: seenHand + visibleMainCards(site))
        pool.shuffle(using: &game.rng)
        let handCount = hiddenHand ? (site.handCount ?? site.hand?.count ?? 0) : 0
        player.hand = seenHand + Array(pool.prefix(handCount))
        let rest = Array(pool.dropFirst(handCount))
        player.deck = Array(rest.prefix(site.deckCount ?? rest.count))
        game.players[side] = player
        applyPowerResiduals(&game, side: side, site: site, index: index)
    }

    func visibleMainCards(_ site: SitePlayer) -> [Int] {
        let field = site.field ?? []
        let attached = field.flatMap { $0.attachments ?? [] } + (site.legends ?? []).flatMap { $0.attachments ?? [] }
        let units = field.compactMap { resolver.id(of: $0) }.filter { catalog.data[$0].kind != .legend }
        return units + resolver.ids(of: attached) + resolver.ids(of: site.trash) + resolver.ids(of: site.eddies)
    }

    func remaining(_ cards: [Int], minus used: [Int]) -> [Int] {
        var pool = cards
        for id in used {
            if let position = pool.firstIndex(of: id) { pool.remove(at: position) }
        }
        return pool
    }

    func legends(_ cards: [SiteCard], deck: DeckList, side: Int, index: inout SiteIndex) -> [LegendSlot] {
        let ordered = cards.sorted { ($0.slotIndex ?? 0) < ($1.slotIndex ?? 0) }
        let revealed = ordered.compactMap { $0.isHidden ? nil : resolver.id(of: $0) }
        var hidden = remaining(deck.legends, minus: revealed)
        var slots: [LegendSlot] = []
        for card in ordered {
            let known = card.isHidden ? nil : resolver.id(of: card)
            guard let id = known ?? (hidden.isEmpty ? nil : hidden.removeFirst()) else { continue }
            let faceUp = known != nil && card.faceDown != true
            index.legendSiteIds[side].append(card.id)
            slots.append(LegendSlot(cardId: id, faceUp: faceUp, spent: !card.isReady, gears: resolver.ids(of: card.attachments)))
        }
        if slots.isEmpty { return deck.legends.map { LegendSlot(cardId: $0) } }
        return slots
    }

    func applyPowerResiduals(_ game: inout Game, side: Int, site: SitePlayer, index: SiteIndex) {
        for card in site.field ?? [] {
            guard let sitePower = card.power, let uid = index.unitUid[card.id], let position = game.unitIndex(side, uid) else { continue }
            let computed = game.power(side, game.players[side].field[position], attacking: false)
            if sitePower != computed { game.players[side].field[position].bonusPower += sitePower - computed }
        }
    }
}
