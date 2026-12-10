struct SiteStep {
    let action: SearchAction
    let plan: SearchAction
}

extension Game {
    mutating func siteMainStep(_ p: Int, usable: (SearchAction) -> Bool = { _ in true }) -> SiteStep {
        let config = policies[p].config
        let actions = candidateActions(p).filter { $0 == .endTurn || usable(firstConcreteStep(of: $0, p)) }
        guard actions.count > 1 else { return SiteStep(action: .endTurn, plan: .endTurn) }
        var worlds: [Game] = []
        for _ in 0..<config.samples { worlds.append(determinizedWorld(for: p)) }
        let scores = quickScores(actions, worlds: worlds, for: p)
        guard let choice = deepChoice(actions, worlds: worlds, scores: scores, config: config, for: p) else {
            return SiteStep(action: .endTurn, plan: .endTurn)
        }
        let plan = actions[choice]
        return SiteStep(action: firstConcreteStep(of: plan, p), plan: plan)
    }

    func firstConcreteStep(of plan: SearchAction, _ p: Int) -> SearchAction {
        switch plan {
        case .greedyTurn: return firstPlannedStep(p, reserve: 0, attacks: true, keepBlockersHome: false, callEarly: true)
        case .guardHome: return firstPlannedStep(p, reserve: 0, attacks: true, keepBlockersHome: true, callEarly: false)
        case .bluff(let reserve): return firstPlannedStep(p, reserve: reserve, attacks: false, keepBlockersHome: false, callEarly: false)
        default: return plan
        }
    }

    func firstPlannedStep(_ p: Int, reserve: Int, attacks: Bool, keepBlockersHome: Bool, callEarly: Bool) -> SearchAction {
        if let id = sellCandidate(p) { return .sell(id) }
        if callEarly, availableMana(p) >= 2, canCallInMainPhase(p) { return .call }
        if let main = bestMainAction(p, reserve: reserve) { return searchAction(for: main, p) }
        if attacks, let attack = bestAttack(p, keepBlockersHome: keepBlockersHome) { return .attack(attack.uid, attack.target) }
        if availableMana(p) > reserve, canCallInMainPhase(p) { return .call }
        return .endTurn
    }

    func sellCandidate(_ p: Int) -> Int? {
        guard !players[p].flags.sold else { return nil }
        let totalEddies = players[p].eddiesReady + players[p].eddiesSpent
        guard players[p].hand.count >= 2, totalEddies < 6 || players[p].hand.count >= 6 else { return nil }
        let sellable = players[p].hand.filter { stats($0).isSellable && stats($0).kind != .legend }
        return sellable.min { keepValue(p, $0) < keepValue(p, $1) }
    }

    func canCallInMainPhase(_ p: Int) -> Bool {
        !players[p].flags.called && availableMana(p) >= 1 && players[p].legends.contains { !$0.faceUp }
    }

    func searchAction(for main: MainAction, _ p: Int) -> SearchAction {
        switch main {
        case .ability(let use): return .ability(use)
        case .play(let handIndex): return .play(players[p].hand[handIndex], nil)
        case .goSolo(let slot): return .goSolo(slot)
        }
    }
}
