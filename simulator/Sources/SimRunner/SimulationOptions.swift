import Foundation
import SimCore

public struct SimulationOptions: Sendable, Equatable {
    public var deckPaths: [String] = []
    public var games = 2000
    public var seed: UInt64 = 42
    public var trace = false
    public var tournaments = 0
    public var search = true
    public var versus = false
    public var bestOf = 3
    public var markdownPath: String?
    public var samples = 3
    public var depth = 3
    public var shortlist = 4
    public var workers = ProcessInfo.processInfo.activeProcessorCount
    public var coverage = false
    public var live = true
    public var bluff = SearchConfig.defaultBluff
    public var bluffExplicit = false
    public var opponentBudget = SearchConfig().opponentBudget
    public var oldSeats = OldSeats.none
    public var bluffSeats = BluffSeats.both
    public var cardStats = false
    public var gauntlet = false
    public var mcts = false
    public var iterations = SearchConfig.defaultIterations
    public var exploration = SearchConfig.defaultExploration
    public var worlds = SearchConfig.defaultWorlds
    public var blockLookahead: Bool?
    public var blockSamples = SearchConfig.defaultBlockSamples
    public var blockDepth = SearchConfig.defaultBlockDepth
    public var secondSeat: SeatAI?
    public var swapSeats = false

    public init() {}

    public var ai: MainAI {
        get {
            if !search { return .greedy }
            if versus { return .versus }
            return mcts ? .mcts : .search
        }
        set {
            search = newValue != .greedy
            versus = newValue == .versus
            mcts = newValue == .mcts
        }
    }

    public var searchConfig: SearchConfig {
        config(mcts: mcts, blockLookahead: blockLookahead ?? mcts)
    }

    public func config(mcts: Bool, blockLookahead: Bool) -> SearchConfig {
        SearchConfig(samples: samples, depth: depth, shortlist: shortlist, opponentBudget: opponentBudget, bluff: bluff,
                     blockLookahead: blockLookahead, blockSamples: blockSamples, blockDepth: blockDepth,
                     mcts: mcts, iterations: iterations, exploration: exploration, worlds: worlds)
    }

    public var policy: Policy { Policy(search: search, config: searchConfig) }

    public func seatPolicy(_ seat: SeatAI) -> Policy {
        switch seat {
        case .greedy: return Policy(search: false, config: config(mcts: false, blockLookahead: false))
        case .search: return Policy(search: true, config: config(mcts: false, blockLookahead: false))
        case .mcts: return Policy(search: true, config: config(mcts: true, blockLookahead: true))
        }
    }

    public var seatPolicies: [Policy] {
        var seats = versus ? [policy, Policy(search: false, config: searchConfig)] : [policy, policy]
        if let secondSeat { seats[1] = seatPolicy(secondSeat) }
        if bluffSeats == .firstOnly {
            seats[0].config.bluff = true
            seats[1].config.bluff = false
        }
        switch oldSeats {
        case .none: break
        case .second: seats[1] = seats[1].legacy
        case .both: seats = seats.map(\.legacy)
        }
        return seats
    }
}

public enum MainAI: String, Sendable, CaseIterable {
    case search
    case greedy
    case versus
    case mcts
}

public enum SeatAI: String, Sendable, CaseIterable {
    case greedy
    case search
    case mcts
}

public enum OldSeats: Sendable, CaseIterable {
    case none
    case second
    case both
}

public enum BluffSeats: Sendable, CaseIterable {
    case both
    case firstOnly
}
