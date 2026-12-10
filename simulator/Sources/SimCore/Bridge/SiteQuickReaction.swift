struct SiteQuickPlan {
    let cardId: Int
    let siteCardId: String
    let gain: Double
}

enum SiteQuickMove {
    case ability(AbilityUse)
    case program(Int)
}

extension Game {
    func isQuickProgram(_ id: Int) -> Bool {
        catalog.data[id].kind == .program && catalog.data[id].rulesText.contains("{Quick}")
    }

    func quickMoves(_ d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> [(cardId: Int, move: SiteQuickMove)] {
        let reaction = reactionSubject(defender: d, attacker: a, attackerUid: attackerUid, target: target)
        var moves = abilityUses(d, timing: reaction.timing, subject: reaction.subject).map { (cardId: $0.cardId, move: SiteQuickMove.ability($0)) }
        var seen = Set(moves.map(\.cardId))
        for id in players[d].hand where isQuickProgram(id) && !seen.contains(id) && effectiveCost(d, id) <= availableMana(d) {
            seen.insert(id)
            moves.append((id, .program(id)))
        }
        return moves
    }

    mutating func applyQuick(_ move: SiteQuickMove, defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> Int? {
        switch move {
        case .ability(let use):
            let reaction = reactionSubject(defender: d, attacker: a, attackerUid: attackerUid, target: target)
            guard activate(d, use, subject: reaction.subject) else { return nil }
            return reaction.timing == .rivalAttacksGigs ? use.option.stealReduction : 0
        case .program(let id):
            guard let index = players[d].hand.firstIndex(of: id), playFromHand(d, handIndex: index) else { return nil }
            return 0
        }
    }

    mutating func resolveIncoming(attacker a: Int, attackerUid: Int, target: AttackTarget, penalty: Int) {
        guard !isOver, unit(a, attackerUid) != nil else { return }
        switch target {
        case .gigs:
            resolveSteal(a, attackerUid: attackerUid, penalty: penalty)
        case .unit(let uid):
            guard unit(1 - a, uid) != nil else { return }
            resolveFight(a, attackerUid: attackerUid, defenderUid: uid)
        }
    }

    mutating func quickReactionGains(defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget, samples: Int) -> [(cardId: Int, move: SiteQuickMove, gain: Double)] {
        let moves = quickMoves(d, attacker: a, attackerUid: attackerUid, target: target)
        guard !moves.isEmpty else { return [] }
        var totals = [Double](repeating: 0, count: moves.count)
        var counts = [Int](repeating: 0, count: moves.count)
        for _ in 0..<max(1, samples) {
            let world = determinizedWorld(for: d)
            var passed = world
            passed.resolveIncoming(attacker: a, attackerUid: attackerUid, target: target, penalty: 0)
            let baseline = passed.evaluate(d)
            for (index, entry) in moves.enumerated() {
                var reacted = world
                guard let penalty = reacted.applyQuick(entry.move, defender: d, attacker: a, attackerUid: attackerUid, target: target) else { continue }
                reacted.resolveIncoming(attacker: a, attackerUid: attackerUid, target: target, penalty: penalty)
                totals[index] += reacted.evaluate(d) - baseline
                counts[index] += 1
            }
        }
        return moves.indices.compactMap { index in
            counts[index] > 0 ? (moves[index].cardId, moves[index].move, totals[index] / Double(counts[index])) : nil
        }
    }
}

extension SiteDecider {
    static let quickMargin = 15.0
    static let quickSamples = 4
    static let useQuickLabel = "USE QUICK"

    func isQuickWindow(_ action: SiteAction) -> Bool {
        action.label?.uppercased() == SiteDecider.useQuickLabel || SiteVerb.quick.matches(action)
    }

    mutating func quickPlan(attackerUid: Int, target: AttackTarget) -> SiteQuickPlan? {
        let gains = game.quickReactionGains(defender: me, attacker: rival, attackerUid: attackerUid, target: target, samples: SiteDecider.quickSamples)
        var best: SiteQuickPlan?
        for entry in gains where entry.gain > SiteDecider.quickMargin && entry.gain > (best?.gain ?? -Double.infinity) {
            guard let siteId = siteCardId(of: entry.move, cardId: entry.cardId) else { continue }
            best = SiteQuickPlan(cardId: entry.cardId, siteCardId: siteId, gain: entry.gain)
        }
        return best
    }

    func siteCardId(of move: SiteQuickMove, cardId: Int) -> String? {
        switch move {
        case .program(let id):
            return (mapper.me.hand ?? []).first { resolver.id(of: $0) == id }?.id
        case .ability(let use):
            return mapper.sourceSiteId(of: use)
        }
    }

    func quickFollowUp(_ pending: SitePending, actions: [SiteAction]) -> SiteResponse? {
        guard pending.type != "defense", let memo, let quick = memo["quick"]?.stringValue,
              memo["turn"]?.intValue == state.game?.turnNumber else { return nil }
        if let action = actions.first(where: { $0.referencedIds.contains(quick) }) {
            return SiteResponse(action: action, reason: "Quick : je joue la carte prévue.")
        }
        if let name = memo["quickCard"]?.stringValue?.uppercased(), let action = actions.first(where: { ($0.label ?? "").uppercased().contains(name) }) {
            return SiteResponse(action: action, reason: "Quick : je choisis \(name).")
        }
        return nil
    }
}
