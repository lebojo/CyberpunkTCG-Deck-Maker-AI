extension Game {
    static let reactionWindowLimit = 20

    func canCallInReaction(_ p: Int) -> Bool {
        availableMana(p) >= 1 && !players[p].usage.calls.contains { $0.turn == turn } && players[p].legends.contains { !$0.faceUp }
    }

    func incomingAttack(attacker a: Int, attackerUid: Int, target: AttackTarget, viewer: Int) -> IncomingAttack? {
        guard let attackingUnit = unit(a, attackerUid) else { return nil }
        let attackPower = power(a, attackingUnit, attacking: true)
        var targetCard: Int?
        if case .unit(let uid) = target { targetCard = unit(1 - a, uid)?.cardId }
        return IncomingAttack(attackerUid: attackerUid, attackerCardId: attackingUnit.cardId, power: attackPower, target: target,
                              targetCardId: targetCard, steals: stealCount(forPower: attackPower), byRival: viewer != a)
    }

    func blockReactions(defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> [(ReactionOption.Category, String, Int?, Int?, ReactionMove)] {
        guard let attackingUnit = unit(a, attackerUid), !isUnblockable(attackingUnit, owner: a) else { return [] }
        return players[d].field.filter { unit in
            guard !unit.spent, isBlocker(d, unit) else { return false }
            if case .unit(let uid) = target, uid == unit.uid { return false }
            return true
        }.map { blocker in
            let blockPower = power(d, blocker, attacking: false)
            return (.block, "Bloquer avec \(name(blocker.cardId)) (\(blockPower))", blocker.cardId, blockPower, .block(uid: blocker.uid))
        }
    }

    func reactionSubject(defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> (timing: AbilityTiming, subject: QuerySubject) {
        switch target {
        case .gigs: return (.rivalAttacksGigs, .attack(owner: a, uid: attackerUid))
        case .unit(let uid): return (.fight, .fight(ownUid: uid, otherUid: attackerUid))
        }
    }

    func attackReactions(defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> [ReactionOption] {
        let blocks = blockReactions(defender: d, attacker: a, attackerUid: attackerUid, target: target)
        var moves: [(ReactionOption.Category, String, Int?, Int?, ReactionMove)] = [(.pass, blocks.isEmpty ? "Laisser passer" : "Ne pas bloquer", nil, nil, .pass)]
        moves += blocks
        if canCallInReaction(d) {
            moves += legendCalls(d).map { (.call, $0.title, $0.cardId, nil, .call(slot: $0.slot)) }
        }
        let reaction = reactionSubject(defender: d, attacker: a, attackerUid: attackerUid, target: target)
        moves += abilityUses(d, timing: reaction.timing, subject: reaction.subject).map { use in
            (.quick, abilityTitle(d, use), use.cardId, nil, .ability(use))
        }
        return reactionOptions(moves)
    }

    func reactionOptions(_ moves: [(ReactionOption.Category, String, Int?, Int?, ReactionMove)]) -> [ReactionOption] {
        moves.enumerated().map { index, entry in
            ReactionOption(id: index, category: entry.0, title: entry.1, cardId: entry.2, power: entry.3, move: entry.4)
        }
    }

    mutating func humanReact(defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget, stealPenalty: inout Int, controller: any SeatController) -> FieldUnit? {
        for _ in 0..<Game.reactionWindowLimit {
            guard !isOver, !controller.isAbandoned,
                  let attack = incomingAttack(attacker: a, attackerUid: attackerUid, target: target, viewer: d) else { return nil }
            let options = attackReactions(defender: d, attacker: a, attackerUid: attackerUid, target: target)
            guard options.count > 1 else { return nil }
            let choice = controller.chooseReaction(snapshot(for: d), attack: attack, stage: .attackDeclared, options: options)
            switch choice.move {
            case .pass:
                return nil
            case .block(let uid):
                return unit(d, uid)
            case .call(let slot):
                callLegend(d, randomizedCallSlot(d, slot), free: false)
            case .ability(let use):
                let reaction = reactionSubject(defender: d, attacker: a, attackerUid: attackerUid, target: target)
                if activate(d, use, subject: reaction.subject), reaction.timing == .rivalAttacksGigs {
                    stealPenalty += use.option.stealReduction
                }
            }
        }
        return nil
    }

    mutating func humanFightTrick(side: Int, attacker: Int, attackerUid: Int, defenderUid: Int, controller: any SeatController) -> Bool {
        guard !controller.isAbandoned,
              let attack = incomingAttack(attacker: attacker, attackerUid: attackerUid, target: .unit(defenderUid), viewer: side) else { return false }
        let ownUid = side == attacker ? attackerUid : defenderUid
        let otherUid = side == attacker ? defenderUid : attackerUid
        let subject = QuerySubject.fight(ownUid: ownUid, otherUid: otherUid)
        let uses = abilityUses(side, timing: .fight, subject: subject)
        guard !uses.isEmpty else { return false }
        let options = reactionOptions([(.pass, "Ne rien jouer", nil, nil, .pass)] + uses.map { use in
            (.quick, abilityTitle(side, use), use.cardId, nil, .ability(use))
        })
        let choice = controller.chooseReaction(snapshot(for: side), attack: attack, stage: .fight, options: options)
        guard case .ability(let use) = choice.move else { return false }
        return activate(side, use, subject: subject)
    }

    func humanStealPick(_ p: Int, pool: [Gig], remaining: Int, controller: any SeatController) -> Int? {
        guard !pool.isEmpty else { return nil }
        guard pool.count > remaining, !controller.isAbandoned else { return pool.indices.first }
        let choice = controller.chooseStolenGig(snapshot(for: p), gigs: pool, remaining: remaining)
        return pool.indices.contains(choice) ? choice : pool.indices.first
    }
}
