enum ValueEncoding {
    static let bagCount = 5
    static let gigSlots = 7
    static let unitSlots = 5
    static let unitFields = 6
    static let fixerDice = [4, 6, 8, 10, 12, 20]
    static let globalCount = 7
    static let sideCount = 2 + gigSlots * 2 + fixerDice.count + 2 + 6 + 4 + 11 + unitSlots * unitFields
    static let denseCount = globalCount + 2 * sideCount
    static let cardSlots = 160
}

struct ValueFeatureWriter {
    let dense: UnsafeMutableBufferPointer<Float>
    let cards: UnsafeMutableBufferPointer<Int32>
    let catalogSize: Int
    var denseIndex = 0
    var cardIndex = 0

    init(dense: UnsafeMutableBufferPointer<Float>, cards: UnsafeMutableBufferPointer<Int32>, catalogSize: Int) {
        self.dense = dense
        self.cards = cards
        self.catalogSize = catalogSize
    }

    mutating func add(_ value: Double) {
        dense[denseIndex] = Float(value)
        denseIndex += 1
    }

    mutating func add(_ value: Int) {
        add(Double(value))
    }

    mutating func add(_ value: Bool) {
        add(value ? 1.0 : 0.0)
    }

    mutating func addCard(bag: Int, _ id: Int) {
        guard cardIndex < cards.count else { return }
        cards[cardIndex] = Int32(bag * catalogSize + id)
        cardIndex += 1
    }
}

extension Game {
    func writeValueFeatures(for me: Int, into writer: inout ValueFeatureWriter, includeDeck: Bool = true) {
        let rival = 1 - me
        writer.add(turn)
        writer.add(active == me)
        writer.add(overtime)
        writer.add(emptyFixerStreak)
        writer.add(turn % 2)
        writer.add(defenseBalance(me))
        writer.add((hasMoreStreetCred(me) ? 1 : 0) - (hasLessStreetCred(me) ? 1 : 0))
        writeSideFeatures(me, into: &writer)
        writeSideFeatures(rival, into: &writer)
        for id in players[me].hand { writer.addCard(bag: 0, id) }
        writeBoardCards(me, bag: 1, into: &writer)
        writeBoardCards(rival, bag: 2, into: &writer)
        for id in players[rival].trash { writer.addCard(bag: 3, id) }
        if includeDeck {
            for id in players[me].deck { writer.addCard(bag: 4, id) }
        }
    }

    func writeBoardCards(_ p: Int, bag: Int, into writer: inout ValueFeatureWriter) {
        for unit in players[p].field {
            writer.addCard(bag: bag, unit.cardId)
            for gear in unit.gears { writer.addCard(bag: bag, gear) }
        }
        for legend in players[p].legends {
            if legend.faceUp { writer.addCard(bag: bag, legend.cardId) }
            for gear in legend.gears { writer.addCard(bag: bag, gear) }
        }
    }

    func writeSideFeatures(_ p: Int, into writer: inout ValueFeatureWriter) {
        let gigs = players[p].gigs
        writer.add(gigs.count)
        writer.add(streetCred(p) ?? 0)
        withUnsafeTemporaryAllocation(of: Gig.self, capacity: max(1, gigs.count)) { sorted in
            var count = 0
            for gig in gigs {
                var position = count
                while position > 0, (sorted[position - 1].value, sorted[position - 1].sides) < (gig.value, gig.sides) {
                    sorted[position] = sorted[position - 1]
                    position -= 1
                }
                sorted[position] = gig
                count += 1
            }
            for slot in 0..<ValueEncoding.gigSlots {
                writer.add(slot < count ? sorted[slot].value : 0)
                writer.add(slot < count ? sorted[slot].sides : 0)
            }
        }
        let fixer = players[p].fixer
        for die in ValueEncoding.fixerDice { writer.add(fixer.contains(die)) }
        writer.add(minGigCount(p))
        writer.add(maxGigCount(p))
        writer.add(players[p].eddiesReady)
        writer.add(players[p].eddiesSpent)
        writer.add(availableMana(p))
        writer.add(players[p].hand.count)
        writer.add(players[p].deck.count)
        writer.add(players[p].trash.count)
        var faceUp = 0
        var spentLegends = 0
        var legendGears = 0
        for legend in players[p].legends {
            if legend.faceUp { faceUp += 1 }
            if legend.spent { spentLegends += 1 }
            legendGears += legend.gears.count
        }
        writer.add(faceUp)
        writer.add(players[p].legends.count - faceUp)
        writer.add(spentLegends)
        writer.add(legendGears)
        let field = players[p].field
        withUnsafeTemporaryAllocation(of: ValueUnitSummary.self, capacity: ValueEncoding.unitSlots) { top in
            var kept = 0
            var ready = 0
            var blockers = 0
            var readyBlockers = 0
            var lagging = 0
            var attackSum = 0
            var defendSum = 0
            var attackMax = 0
            var threat = 0.0
            var gears = 0
            var legendsOnField = 0
            for unit in field {
                let attack = power(p, unit, attacking: true)
                let defend = power(p, unit, attacking: false)
                let blocker = isBlocker(p, unit)
                if !unit.spent { ready += 1 }
                if blocker { blockers += 1 }
                if blocker && !unit.spent { readyBlockers += 1 }
                if unit.lagging { lagging += 1 }
                attackSum += attack
                defendSum += defend
                attackMax = max(attackMax, attack)
                threat += Double(attack) * 1.5 + Double(stats(unit.cardId).costValue) + Double(unit.gears.count) * 2 + (blocker ? 3 : 0) + profile(unit.cardId).hints.threatBonus + (unit.isLegend ? 4 : 0)
                gears += unit.gears.count
                if unit.isLegend { legendsOnField += 1 }
                let summary = ValueUnitSummary(attack: attack, defend: defend, spent: unit.spent, blocker: blocker, legend: unit.isLegend, gears: unit.gears.count)
                var position = min(kept, ValueEncoding.unitSlots - 1)
                guard kept < ValueEncoding.unitSlots || top[position].ranksBelow(summary) else { continue }
                while position > 0, top[position - 1].ranksBelow(summary) {
                    top[position] = top[position - 1]
                    position -= 1
                }
                top[position] = summary
                kept = min(kept + 1, ValueEncoding.unitSlots)
            }
            writer.add(field.count)
            writer.add(ready)
            writer.add(blockers)
            writer.add(readyBlockers)
            writer.add(lagging)
            writer.add(attackSum)
            writer.add(defendSum)
            writer.add(attackMax)
            writer.add(threat)
            writer.add(gears)
            writer.add(legendsOnField)
            for slot in 0..<ValueEncoding.unitSlots {
                if slot < kept {
                    writer.add(top[slot].attack)
                    writer.add(top[slot].defend)
                    writer.add(top[slot].spent)
                    writer.add(top[slot].blocker)
                    writer.add(top[slot].legend)
                    writer.add(top[slot].gears)
                } else {
                    for _ in 0..<ValueEncoding.unitFields { writer.add(0) }
                }
            }
        }
    }
}

struct ValueUnitSummary {
    let attack: Int
    let defend: Int
    let spent: Bool
    let blocker: Bool
    let legend: Bool
    let gears: Int

    func ranksBelow(_ other: ValueUnitSummary) -> Bool {
        (attack, defend) < (other.attack, other.defend)
    }
}
