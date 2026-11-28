extension Game {
    func humanController(_ p: Int) -> (any SeatController)? {
        guard let human = policyStore.human, human.side == p else { return nil }
        return human.controller
    }

    mutating func detachHumanSeat() {
        guard policyStore.human != nil else { return }
        policyStore = PolicyStore(policyStore.pair)
    }

    mutating func humanMainPhase(_ p: Int, controller: any SeatController) {
        while !isOver, !controller.isAbandoned {
            let actions = humanActions(p)
            let choice = controller.chooseAction(snapshot(for: p), actions: actions)
            guard !choice.endsTurn, !controller.isAbandoned else { return }
            if !perform(choice.move, p) { note("P\(p) action impossible : \(choice.title)") }
        }
    }

    mutating func perform(_ move: HumanMove, _ p: Int) -> Bool {
        switch move {
        case .search(let action):
            return apply(action, p)
        case .call(let slot):
            guard !players[p].flags.called, players[p].legends.indices.contains(slot), !players[p].legends[slot].faceUp else { return false }
            callLegend(p, randomizedCallSlot(p, slot), free: false)
            return players[p].flags.called
        }
    }

    func humanActions(_ p: Int) -> [PlayerAction] {
        var moves: [(PlayerAction.Category, String, Int?, HumanMove)] = []
        let player = players[p]
        let mana = availableMana(p)
        for id in distinctSorted(player.hand) where stats(id).kind != .legend && effectiveCost(p, id) <= mana && hasPlayEffect(id) {
            if stats(id).kind == .gear {
                for target in humanEquipTargets(p) {
                    moves.append((.play, "Jouer \(name(id)) sur \(equipTargetName(p, target)) (\(effectiveCost(p, id)) €$)", id, .search(.play(id, target))))
                }
            } else {
                moves.append((.play, "Jouer \(name(id)) (\(effectiveCost(p, id)) €$)", id, .search(.play(id, nil))))
            }
        }
        if !player.flags.sold {
            for id in distinctSorted(player.hand) where stats(id).isSellable && stats(id).kind != .legend {
                moves.append((.sell, "Vendre \(name(id))", id, .search(.sell(id))))
            }
        }
        if !player.flags.called, mana >= 1 {
            for call in legendCalls(p) {
                moves.append((.call, call.title, call.cardId, .call(slot: call.slot)))
            }
        }
        for use in humanAbilityUses(p) {
            moves.append((.ability, abilityTitle(p, use), use.cardId, .search(.ability(use))))
        }
        for (slot, legend) in player.legends.enumerated() where canGoSolo(p, slot: slot) {
            moves.append((.goSolo, "Go Solo : \(name(legend.cardId)) (\(goSoloCost(p, slot: slot) ?? 0) €$)", legend.cardId, .search(.goSolo(slot))))
        }
        for attacker in attackersAvailable(p) {
            let attackPower = power(p, attacker, attacking: true)
            if canStealGigs(p, attacker) {
                moves.append((.attack, "Attaquer les Gigs avec \(name(attacker.cardId)) (\(attackPower))", attacker.cardId, .search(.attack(attacker.uid, .gigs))))
            }
            for target in validUnitTargets(p, attacker) {
                let title = "Attaquer \(name(target.cardId)) (\(power(1 - p, target, attacking: false))) avec \(name(attacker.cardId)) (\(attackPower))"
                moves.append((.attack, title, attacker.cardId, .search(.attack(attacker.uid, .unit(target.uid)))))
            }
        }
        moves.append((.endTurn, "Finir le tour", nil, .search(.endTurn)))
        return moves.enumerated().map { index, entry in
            PlayerAction(id: index, category: entry.0, title: entry.1, cardId: entry.2, move: entry.3)
        }
    }

    func hasPlayEffect(_ id: Int) -> Bool {
        stats(id).kind != .program || profile(id).listens.contains(.programResolves)
    }

    func legendCalls(_ p: Int) -> [(slot: Int, title: String, cardId: Int?)] {
        let legends = players[p].legends
        let hidden = legends.indices.filter { !legends[$0].faceUp }
        var calls = hidden.filter { ownerKnowsLegend(p, slot: $0) }.map { slot in
            (slot: slot, title: "Appeler \(name(legends[slot].cardId)) (1 €$)", cardId: Optional(legends[slot].cardId))
        }
        if let unknown = hidden.first(where: { !ownerKnowsLegend(p, slot: $0) }) {
            calls.append((slot: unknown, title: "Appeler une Légende au hasard (1 €$)", cardId: nil))
        }
        return calls
    }

    func distinctSorted(_ ids: [Int]) -> [Int] {
        Set(ids).sorted { (name($0), $0) < (name($1), $1) }
    }

    func humanEquipTargets(_ p: Int) -> [EquipTarget] {
        let units = players[p].field.map { EquipTarget.unit($0.uid) }
        let legends = players[p].legends.indices.filter { players[p].legends[$0].faceUp }.map { EquipTarget.legend($0) }
        return units + legends
    }

    func equipTargetName(_ p: Int, _ target: EquipTarget) -> String {
        switch target {
        case .unit(let uid): return unit(p, uid).map { name($0.cardId) } ?? "?"
        case .legend(let slot): return "la Légende \(name(players[p].legends[slot].cardId))"
        }
    }

    func canGoSolo(_ p: Int, slot: Int) -> Bool {
        let legend = players[p].legends[slot]
        guard legend.faceUp, !legend.spent, profile(legend.cardId).keywords.contains(.goSolo), let cost = goSoloCost(p, slot: slot) else { return false }
        return cost <= availableMana(p) - 1
    }

    func humanAbilityUses(_ p: Int) -> [AbilityUse] {
        var kept: [AbilityUse] = []
        func keep(_ use: AbilityUse) {
            if !kept.contains(where: { $0.source == use.source && $0.option.ability == use.option.ability && $0.option.target == use.option.target }) {
                kept.append(use)
            }
        }
        for timing in [AbilityTiming.mainAction, .beforeAttacks, .endOfMainPhase] {
            abilityUses(p, timing: timing).forEach(keep)
        }
        for unit in players[p].field {
            for use in abilityUses(p, timing: .beforeAttack, subject: .attack(owner: p, uid: unit.uid)) {
                if case .hand = use.source { keep(use) }
            }
        }
        return kept
    }

    mutating func randomizedCallSlot(_ p: Int, _ slot: Int) -> Int {
        guard !ownerKnowsLegend(p, slot: slot) else { return slot }
        let unknown = players[p].legends.indices.filter { !players[p].legends[$0].faceUp && !ownerKnowsLegend(p, slot: $0) }
        guard unknown.count > 1 else { return slot }
        return unknown[Int.random(in: 0..<unknown.count, using: &rng)]
    }

    func abilityTitle(_ p: Int, _ use: AbilityUse) -> String {
        let ability = catalog.abilities[use.cardId].first { $0.index == use.option.ability }
        var title = "\(name(use.cardId)) : \(ability?.name ?? "capacité")"
        if let target = abilityTargetName(use.option.target) { title += " → \(target)" }
        if use.option.eddieCost > 0 { title += " (\(use.option.eddieCost) €$)" }
        return title
    }

    func abilityTargetName(_ target: AbilityTarget) -> String? {
        switch target {
        case .none: return nil
        case .card(let id): return name(id)
        case .unit(let owner, let uid): return unit(owner, uid).map { name($0.cardId) }
        case .gig(let owner, let index):
            guard players[owner].gigs.indices.contains(index) else { return nil }
            let gig = players[owner].gigs[index]
            return "Gig d\(gig.sides) (\(gig.value))"
        case .mode(let mode): return "mode \(mode + 1)"
        }
    }
}
