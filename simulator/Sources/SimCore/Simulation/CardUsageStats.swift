public struct CardTally: Sendable, Equatable {
    public internal(set) var games = 0
    public internal(set) var score = 0.0

    mutating func add(_ value: Double) {
        games += 1
        score += value
    }

    mutating func merge(_ other: CardTally) {
        games += other.games
        score += other.score
    }

    public var winRate: Double? { games == 0 ? nil : score / Double(games) }
}

public struct ImpactTally: Sendable, Equatable {
    public static let swingThreshold = 0.1

    public internal(set) var count = 0
    public internal(set) var sum = 0.0
    public internal(set) var swings = 0

    mutating func add(_ impact: Double) {
        count += 1
        sum += impact
        if impact >= Self.swingThreshold { swings += 1 }
    }

    mutating func merge(_ other: ImpactTally) {
        count += other.count
        sum += other.sum
        swings += other.swings
    }

    public var average: Double? { count == 0 ? nil : sum / Double(count) }
    public var swingRate: Double? { count == 0 ? nil : Double(swings) / Double(count) }
}

public struct CardLine: Sendable, Equatable {
    public internal(set) var seen = CardTally()
    public internal(set) var early = CardTally()
    public internal(set) var played = CardTally()
    public internal(set) var sold = CardTally()
    public internal(set) var stuck = CardTally()
    public internal(set) var called = CardTally()
    public internal(set) var callTurnSum = 0
    public internal(set) var abilityUses = 0
    public internal(set) var wentSolo = CardTally()
    public internal(set) var callImpact = ImpactTally()
    public internal(set) var abilityImpact = ImpactTally()

    public var averageCallTurn: Double? { called.games == 0 ? nil : Double(callTurnSum) / Double(called.games) }

    mutating func merge(_ other: CardLine) {
        seen.merge(other.seen)
        early.merge(other.early)
        played.merge(other.played)
        sold.merge(other.sold)
        stuck.merge(other.stuck)
        called.merge(other.called)
        callTurnSum += other.callTurnSum
        abilityUses += other.abilityUses
        wentSolo.merge(other.wentSolo)
        callImpact.merge(other.callImpact)
        abilityImpact.merge(other.abilityImpact)
    }
}

public struct CardUsageStats: Sendable, Equatable {
    public internal(set) var all = CardTally()
    public internal(set) var cards: [Int: CardLine] = [:]
    public internal(set) var pairs: [Int: CardTally] = [:]

    public init() {}

    mutating func add(_ usage: CardUsage, score: Double) {
        all.add(score)
        let early = usage.early.members
        for (offset, first) in early.enumerated() {
            cards[first, default: CardLine()].early.add(score)
            for second in early[(offset + 1)...] { pairs[Self.pairKey(first, second), default: CardTally()].add(score) }
        }
        for id in usage.seen.members {
            cards[id, default: CardLine()].seen.add(score)
            if usage.played.contains(id) {
                cards[id, default: CardLine()].played.add(score)
            } else if usage.sold.contains(id) {
                cards[id, default: CardLine()].sold.add(score)
            } else {
                cards[id, default: CardLine()].stuck.add(score)
            }
        }
        for call in usage.calls {
            cards[call.cardId, default: CardLine()].called.add(score)
            cards[call.cardId, default: CardLine()].callTurnSum += call.turn
        }
        var soloed = Set<Int>()
        for action in usage.legendActions {
            switch action.kind {
            case .call:
                if let impact = action.impact { cards[action.cardId, default: CardLine()].callImpact.add(impact) }
            case .ability:
                cards[action.cardId, default: CardLine()].abilityUses += 1
                if let impact = action.impact { cards[action.cardId, default: CardLine()].abilityImpact.add(impact) }
            case .goSolo:
                soloed.insert(action.cardId)
            }
        }
        for id in soloed { cards[id, default: CardLine()].wentSolo.add(score) }
    }

    public mutating func merge(_ other: CardUsageStats) {
        all.merge(other.all)
        for (id, line) in other.cards { cards[id, default: CardLine()].merge(line) }
        for (key, tally) in other.pairs { pairs[key, default: CardTally()].merge(tally) }
    }

    public func line(_ id: Int) -> CardLine { cards[id] ?? CardLine() }

    static func pairKey(_ a: Int, _ b: Int) -> Int { min(a, b) << 16 | max(a, b) }

    public func pair(_ a: Int, _ b: Int) -> CardTally { pairs[Self.pairKey(a, b)] ?? CardTally() }

    public func withoutRate(_ tally: CardTally) -> Double? {
        let games = all.games - tally.games
        return games == 0 ? nil : (all.score - tally.score) / Double(games)
    }
}
