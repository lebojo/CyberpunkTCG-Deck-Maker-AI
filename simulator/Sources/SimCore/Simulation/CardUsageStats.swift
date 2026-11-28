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

public struct CardLine: Sendable, Equatable {
    public internal(set) var seen = CardTally()
    public internal(set) var played = CardTally()
    public internal(set) var sold = CardTally()
    public internal(set) var stuck = CardTally()
    public internal(set) var called = CardTally()
    public internal(set) var callTurnSum = 0

    public var averageCallTurn: Double? { called.games == 0 ? nil : Double(callTurnSum) / Double(called.games) }

    mutating func merge(_ other: CardLine) {
        seen.merge(other.seen)
        played.merge(other.played)
        sold.merge(other.sold)
        stuck.merge(other.stuck)
        called.merge(other.called)
        callTurnSum += other.callTurnSum
    }
}

public struct CardUsageStats: Sendable, Equatable {
    public internal(set) var all = CardTally()
    public internal(set) var cards: [Int: CardLine] = [:]

    public init() {}

    mutating func add(_ usage: CardUsage, score: Double) {
        all.add(score)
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
    }

    public mutating func merge(_ other: CardUsageStats) {
        all.merge(other.all)
        for (id, line) in other.cards { cards[id, default: CardLine()].merge(line) }
    }

    public func line(_ id: Int) -> CardLine { cards[id] ?? CardLine() }

    public func withoutRate(_ tally: CardTally) -> Double? {
        let games = all.games - tally.games
        return games == 0 ? nil : (all.score - tally.score) / Double(games)
    }
}
