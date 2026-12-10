public struct CardBits: Sendable, Equatable {
    public static let capacity = 256
    var words: (UInt64, UInt64, UInt64, UInt64) = (0, 0, 0, 0)

    public init() {}

    mutating func insert(_ id: Int) {
        guard id >= 0, id < Self.capacity else { return }
        let bit = UInt64(1) << UInt64(id & 63)
        switch id >> 6 {
        case 0: words.0 |= bit
        case 1: words.1 |= bit
        case 2: words.2 |= bit
        default: words.3 |= bit
        }
    }

    public func contains(_ id: Int) -> Bool {
        guard id >= 0, id < Self.capacity else { return false }
        let bit = UInt64(1) << UInt64(id & 63)
        switch id >> 6 {
        case 0: return words.0 & bit != 0
        case 1: return words.1 & bit != 0
        case 2: return words.2 & bit != 0
        default: return words.3 & bit != 0
        }
    }

    public var members: [Int] {
        var result: [Int] = []
        for (index, word) in [words.0, words.1, words.2, words.3].enumerated() {
            var rest = word
            while rest != 0 {
                result.append(index * 64 + rest.trailingZeroBitCount)
                rest &= rest - 1
            }
        }
        return result
    }

    public static func == (lhs: CardBits, rhs: CardBits) -> Bool {
        lhs.words == rhs.words
    }
}

public struct CardUsage: Sendable, Equatable {
    public static let earlyCards = 10

    public internal(set) var seen = CardBits()
    public internal(set) var early = CardBits()
    var drawn = 0
    public internal(set) var played = CardBits()
    public internal(set) var sold = CardBits()
    public internal(set) var called = CardBits()
    public internal(set) var calls: [Call] = []
    public internal(set) var legendActions: [LegendAction] = []

    public struct Call: Sendable, Equatable {
        public let cardId: Int
        public let turn: Int
    }

    public struct LegendAction: Sendable, Equatable {
        public enum Kind: Sendable, Equatable {
            case call
            case ability
            case goSolo
        }

        public let cardId: Int
        public let kind: Kind
        public let impact: Double?
    }

    public init() {}
}
