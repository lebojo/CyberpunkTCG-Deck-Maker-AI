extension Game {
    static let blockHorizonDecay = 0.7
    static let heuristicBlockTieBreak = 0.5

    func usesBlockLookahead(_ d: Int) -> Bool {
        let policy = policies[d]
        return policy.search && policy.config.blockLookahead && !policy.config.isSimulatedOpponent && !policy.config.legacy
    }

    func blockCandidates(defender d: Int, target: AttackTarget) -> [Int] {
        var result: [Int] = []
        var seen: [BlockerSignature] = []
        for unit in players[d].field where !unit.spent && isBlocker(d, unit) {
            if case .unit(let uid) = target, uid == unit.uid { continue }
            let signature = BlockerSignature(cardId: unit.cardId, gears: unit.gears, power: power(d, unit, attacking: false), keywords: keywords(d, unit).rawValue, lagging: unit.lagging, marks: unit.turnMarks)
            guard !seen.contains(signature) else { continue }
            seen.append(signature)
            result.append(unit.uid)
        }
        return result
    }

    mutating func chooseBlocker(defender d: Int, attacker a: Int, attackerUid: Int, attackPower: Int, attackerCard: Int, target: AttackTarget) -> FieldUnit? {
        let heuristic = bestBlocker(defender: d, attackPower: attackPower, attackerCard: attackerCard, target: target)
        guard usesBlockLookahead(d) else { return heuristic }
        let candidates = blockCandidates(defender: d, target: target)
        guard !candidates.isEmpty else { return heuristic }
        let options: [Int?] = [nil] + candidates
        let values = blockOptionValues(options, defender: d, attacker: a, attackerUid: attackerUid, target: target)
        var best: (option: Int?, value: Double)?
        for (index, option) in options.enumerated() {
            let value = values[index] + (option == heuristic?.uid ? Game.heuristicBlockTieBreak : 0)
            if value > (best?.value ?? -Double.infinity) { best = (option, value) }
        }
        let choice = best?.option.flatMap { unit(d, $0) }
        if tracing {
            let summary = zip(options, values).map { "\($0.map { name(unit(d, $0)?.cardId ?? 0) } ?? "no block") \(Int($1))" }.joined(separator: ", ")
            note("P\(d) block lookahead: \(summary)")
        }
        return choice
    }

    mutating func blockOptionValues(_ options: [Int?], defender d: Int, attacker a: Int, attackerUid: Int, target: AttackTarget) -> [Double] {
        let config = policies[d].config
        let samples = max(1, config.blockSamples)
        var totals = [Double](repeating: 0, count: options.count)
        for _ in 0..<samples {
            let world = determinizedWorld(for: d)
            for (index, option) in options.enumerated() {
                var branch = world
                branch.resolveDeclaredAttack(a, attackerUid: attackerUid, target: target, block: .forced(blockerUid: option))
                totals[index] += branch.valueAfterAttack(defender: d, attacker: a, depth: config.blockDepth)
            }
        }
        return totals.map { $0 / Double(samples) }
    }

    mutating func finishInterruptedTurn(_ p: Int) {
        guard !isOver else { return }
        if endingTurn {
            endTurn(p)
            return
        }
        attackPhase(p)
        if !isOver {
            developBoard(p)
            callLegendIfUseful(p)
            useAbilities(p, timing: .endOfMainPhase)
        }
        finishTurn(p)
    }

    mutating func valueAfterAttack(defender d: Int, attacker a: Int, depth: Int) -> Double {
        finishInterruptedTurn(a)
        var weightedSum = evaluate(d)
        var weightTotal = 1.0
        var weight = 1.0
        for _ in 0..<depth {
            if isOver { break }
            playTurn()
            if policies[a].search { policies[a].search = false }
            weight *= Game.blockHorizonDecay
            weightedSum += evaluate(d) * weight
            weightTotal += weight
        }
        return weightedSum / weightTotal
    }
}

struct BlockerSignature: Equatable {
    let cardId: Int
    let gears: [Int]
    let power: Int
    let keywords: Keyword.RawValue
    let lagging: Bool
    let marks: [Int]
}
