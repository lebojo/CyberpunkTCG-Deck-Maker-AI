struct SiteChoice {
    var action: SiteAction
    var memo: SiteJSON?
}

struct SiteActionMapper {
    let state: SiteState
    let index: SiteIndex
    let resolver: SiteCardResolver
    let game: Game

    var me: SitePlayer { state.me ?? SitePlayer(id: state.seat.playerId) }

    func map(_ action: SearchAction) -> SiteChoice? {
        switch action {
        case .endTurn, .guardHome, .bluff, .greedyTurn:
            return (state.controls?.primaryActions ?? []).first(.endTurn).map { SiteChoice(action: $0) }
        case .sell(let id):
            return handActions(of: id).first(.sell).map { SiteChoice(action: $0) }
        case .call:
            return legendActions().first(.call).map { SiteChoice(action: $0) }
        case .play(let id, let equip):
            return play(id, equip: equip).map { SiteChoice(action: $0) }
        case .goSolo(let slot):
            return legendCard(slot: slot)?.legalActions.first(.goSolo).map { SiteChoice(action: $0) }
        case .attack(let uid, let target):
            return attack(uid, target: target)
        case .ability(let use):
            return ability(use).map { SiteChoice(action: $0) }
        }
    }

    func handActions(of id: Int) -> [SiteAction] {
        (me.hand ?? []).filter { resolver.id(of: $0) == id }.flatMap(\.legalActions)
    }

    func legendActions() -> [SiteAction] {
        (me.legends ?? []).flatMap(\.legalActions)
    }

    func legendCard(slot: Int) -> SiteCard? {
        let ids = index.legendSiteIds[SiteGameBuilder.me]
        guard ids.indices.contains(slot) else { return nil }
        return (me.legends ?? []).first { $0.id == ids[slot] }
    }

    func siteId(of target: EquipTarget) -> String? {
        switch target {
        case .unit(let uid): return index.unitSiteId[uid]
        case .legend(let slot):
            let ids = index.legendSiteIds[SiteGameBuilder.me]
            return ids.indices.contains(slot) ? ids[slot] : nil
        }
    }

    func play(_ id: Int, equip: EquipTarget?) -> SiteAction? {
        let plays = handActions(of: id).all(.play)
        let wanted = equip ?? (game.stats(id).kind == .gear ? game.equipTarget(SiteGameBuilder.me, gear: id) : nil)
        if let wanted, let targetId = siteId(of: wanted), let exact = plays.first(where: { $0.payload?["targetId"]?.stringValue == targetId }) {
            return exact
        }
        return plays.first
    }

    func attack(_ uid: Int, target: AttackTarget) -> SiteChoice? {
        guard let attackerId = index.unitSiteId[uid],
              let card = (me.field ?? []).first(where: { $0.id == attackerId }),
              let declare = card.legalActions.first(.declareAttack) else { return nil }
        let targetMemo: SiteJSON
        switch target {
        case .gigs: targetMemo = .string("player")
        case .unit(let targetUid): targetMemo = .string(index.unitSiteId[targetUid] ?? "player")
        }
        return SiteChoice(action: declare, memo: .object(["attacker": .string(attackerId), "target": targetMemo]))
    }

    func sourceSiteId(of use: AbilityUse) -> String? {
        switch use.source {
        case .field(let uid): return index.unitSiteId[uid]
        case .legend(let slot): return legendCard(slot: slot)?.id
        case .hand(let cardId): return (me.hand ?? []).first { resolver.id(of: $0) == cardId }?.id
        case .gear(let host, _): return siteId(of: host)
        }
    }

    func ability(_ use: AbilityUse) -> SiteAction? {
        guard let sourceId = sourceSiteId(of: use) else { return nil }
        let candidates = state.legalActions.filter { $0.referencedIds.contains(sourceId) }
        return candidates.first(.ability) ?? candidates.first(.quick)
    }
}
