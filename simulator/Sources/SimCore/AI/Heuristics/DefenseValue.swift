struct IncomingAttacker: Sendable, Hashable {
    var power: Int
    var weight: Double
    var unblockable: Bool
}

struct GuardContext: Sendable {
    var incoming: [IncomingAttacker]
    var fullDefense: Double
}

enum DefenseValue {
    static let chumpShare = 0.6

    static func of(blockers: [Int], attackers: [IncomingAttacker], attackWorth: (Int) -> Double) -> Double {
        guard !blockers.isEmpty, !attackers.isEmpty else { return 0 }
        return withUnsafeTemporaryAllocation(of: Int.self, capacity: blockers.count) { available in
            withUnsafeTemporaryAllocation(of: Bool.self, capacity: blockers.count) { used in
                withUnsafeTemporaryAllocation(of: IncomingAttacker.self, capacity: attackers.count) { ordered in
                    withUnsafeTemporaryAllocation(of: IncomingAttacker.self, capacity: attackers.count) { unanswered in
                        var blockerCount = 0
                        for power in blockers {
                            var position = blockerCount
                            while position > 0, available[position - 1] > power {
                                available[position] = available[position - 1]
                                position -= 1
                            }
                            available[position] = power
                            used[blockerCount] = false
                            blockerCount += 1
                        }
                        var attackerCount = 0
                        for attacker in attackers where !attacker.unblockable {
                            var position = attackerCount
                            while position > 0, (ordered[position - 1].power, ordered[position - 1].weight) < (attacker.power, attacker.weight) {
                                ordered.initializeElement(at: position, to: ordered[position - 1])
                                position -= 1
                            }
                            ordered.initializeElement(at: position, to: attacker)
                            attackerCount += 1
                        }
                        var value = 0.0
                        var unansweredCount = 0
                        var remaining = blockerCount
                        for index in 0..<attackerCount {
                            let attacker = ordered[index]
                            var match = -1
                            for slot in 0..<blockerCount where !used[slot] && available[slot] >= attacker.power {
                                match = slot
                                break
                            }
                            guard match >= 0 else {
                                unanswered.initializeElement(at: unansweredCount, to: attacker)
                                unansweredCount += 1
                                continue
                            }
                            used[match] = true
                            remaining -= 1
                            value += attacker.weight * attackWorth(attacker.power)
                        }
                        for index in 0..<unansweredCount where remaining > 0 {
                            let attacker = unanswered[index]
                            for slot in 0..<blockerCount where !used[slot] {
                                used[slot] = true
                                break
                            }
                            remaining -= 1
                            value += chumpShare * attacker.weight * attackWorth(attacker.power)
                        }
                        return value
                    }
                }
            }
        }
    }
}

extension Game {
    static let defenseWeight = 0.5
    static let boardDefenseWeight = 0.25
    static let protectionBase = 4.0
    static let guardWeight = 0.3

    func stealSwing(defender d: Int, steals: Int) -> Double {
        let mine = players[d].gigs.count
        let theirs = players[1 - d].gigs.count
        let taken = min(steals, mine)
        let swing = gigValue(theirs + taken) - gigValue(theirs) + gigValue(mine) - gigValue(mine - taken)
        return Game.defenseWeight * swing
    }

    func readyBlockerPowers(_ d: Int, excluding uid: Int? = nil) -> [Int] {
        players[d].field.filter { !$0.spent && $0.uid != uid && isBlocker(d, $0) }.map { power(d, $0, attacking: false) }
    }

    func incomingAttackers(against d: Int) -> [IncomingAttacker] {
        let rival = 1 - d
        let nextTurn = turn + 1
        var result: [IncomingAttacker] = []
        result.reserveCapacity(players[rival].field.count + 1)
        for unit in players[rival].field where unit.cannotReadyBefore <= nextTurn && unit.cannotAttackBefore <= nextTurn {
            let traits = keywords(rival, unit)
            guard !traits.contains(.cannotAttack), !traits.contains(.cannotStealGigs) else { continue }
            result.append(IncomingAttacker(power: power(rival, unit, attacking: true), weight: 1, unblockable: traits.contains(.unblockable)))
        }
        result.append(contentsOf: rushThreats(from: rival))
        return result
    }

    func rushThreats(from q: Int) -> [IncomingAttacker] {
        let mana = players[q].eddiesReady + players[q].eddiesSpent + players[q].legends.count
        let rushes = { (id: Int) in
            stats(id).kind == .unit && stats(id).costValue <= mana
                && (profile(id).keywords.contains(.adrenaline) || profile(id).keywords.contains(.attacksGigsWhenPlayed))
        }
        let known = knownHandCards(of: q)
        var best: Int?
        func consider(_ id: Int) {
            guard rushes(id) else { return }
            if let current = best, stats(current).power >= stats(id).power { return }
            best = id
        }
        for id in known { consider(id) }
        if let best {
            return [IncomingAttacker(power: stats(best).power, weight: 1, unblockable: profile(best).keywords.contains(.unblockable))]
        }
        let hand = players[q].hand
        let deck = players[q].deck
        var candidates = 0
        for id in hand where rushes(id) {
            candidates += 1
            consider(id)
        }
        for id in deck where rushes(id) {
            candidates += 1
            consider(id)
        }
        guard let best else { return [] }
        let hidden = hand.count - known.count + 1
        let odds = QuickOdds.atLeastOne(poolSize: hand.count - known.count + deck.count, quickCount: candidates, handSize: hidden)
        return [IncomingAttacker(power: stats(best).power, weight: odds, unblockable: profile(best).keywords.contains(.unblockable))]
    }

    func defenseValue(_ d: Int, excluding uid: Int? = nil) -> Double {
        guard !players[d].gigs.isEmpty else { return 0 }
        return defenseValue(d, excluding: uid, against: incomingAttackers(against: d))
    }

    func defenseValue(_ d: Int, excluding uid: Int?, against incoming: [IncomingAttacker]) -> Double {
        guard !players[d].gigs.isEmpty else { return 0 }
        return DefenseValue.of(blockers: readyBlockerPowers(d, excluding: uid), attackers: incoming, attackWorth: { stealSwing(defender: d, steals: stealCount(forPower: $0)) })
    }

    func guardContext(_ p: Int, attackers: [FieldUnit]) -> GuardContext? {
        guard !players[p].gigs.isEmpty, attackers.contains(where: { isBlocker(p, $0) }) else { return nil }
        let incoming = incomingAttackers(against: p)
        return GuardContext(incoming: incoming, fullDefense: defenseValue(p, excluding: nil, against: incoming))
    }

    func guardCost(_ p: Int, _ unit: FieldUnit) -> Double {
        guardCost(p, unit, context: guardContext(p, attackers: [unit]))
    }

    func guardCost(_ p: Int, _ unit: FieldUnit, context: GuardContext?) -> Double {
        guard let context, isBlocker(p, unit) else { return 0 }
        return Game.guardWeight * (context.fullDefense - defenseValue(p, excluding: unit.uid, against: context.incoming))
    }

    func defenseBalance(_ me: Int) -> Double {
        Game.boardDefenseWeight * (active == me ? -defenseValue(1 - me) : defenseValue(me))
    }
}
