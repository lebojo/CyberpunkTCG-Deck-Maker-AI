extension Game {
    func bestBlocker(defender: Int, attackPower: Int, attackerCard: Int, target: AttackTarget) -> FieldUnit? {
        let candidates = players[defender].field.filter { !$0.spent && isBlocker(defender, $0) }
        var best: (unit: FieldUnit, score: Double)?
        let stealN = stealCount(forPower: attackPower)
        let rivalGigs = players[1 - defender].gigs.count
        let defenderOnTheEdge = rivalGigs + stealN >= 6
        let protected = protectedUnitValue(defender: defender, attackPower: attackPower, target: target)
        for candidate in candidates {
            if case .unit(let uid) = target, uid == candidate.uid { continue }
            let blockPower = power(defender, candidate, attacking: false)
            let cost = Double(stats(candidate.cardId).costValue)
            let bonus = profile(candidate.cardId).hints.blockBonus
            var score: Double?
            if blockPower > attackPower {
                score = 30 - cost
            } else if blockPower == attackPower && blockPower > 0 {
                score = 12 - cost + Double(stats(attackerCard).costValue)
            } else if case .gigs = target, stealN > 0 {
                let saved = Double(stealN) * 8
                let loss = cost * 1.5
                if defenderOnTheEdge || saved + bonus >= loss { score = saved - loss + (defenderOnTheEdge ? 15 : 0) }
            } else if let protected {
                let saved = protected - unitThreat(defender, candidate)
                if saved > 2 { score = saved }
            }
            if let value = score { score = value + bonus }
            if let score, score > 0, score > (best?.score ?? 0) { best = (candidate, score) }
        }
        return best?.unit
    }

    func protectedUnitValue(defender: Int, attackPower: Int, target: AttackTarget) -> Double? {
        guard case .unit(let uid) = target, let attacked = unit(defender, uid) else { return nil }
        guard attackPower >= power(defender, attacked, attacking: false) else { return nil }
        return unitThreat(defender, attacked) + (attacked.isLegend ? 10 : 0)
    }
}
