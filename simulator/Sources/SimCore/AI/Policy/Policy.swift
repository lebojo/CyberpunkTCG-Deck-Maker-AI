public struct SearchConfig: Sendable, Hashable {
    public var samples: Int
    public var depth: Int
    public var shortlist: Int
    public var opponentBudget: Int
    public var maxSteps: Int
    public var bluff: Bool
    public var legacy: Bool
    public var isSimulatedOpponent: Bool
    public var blockLookahead: Bool
    public var blockSamples: Int
    public var blockDepth: Int
    public var mcts: Bool
    public var iterations: Int
    public var exploration: Double
    public var treeDepth: Int
    public var worlds: Int

    public init(samples: Int = 3, depth: Int = 3, shortlist: Int = 4, opponentBudget: Int = 1, maxSteps: Int = 18, bluff: Bool = SearchConfig.defaultBluff, legacy: Bool = false, isSimulatedOpponent: Bool = false,
                blockLookahead: Bool = false, blockSamples: Int = SearchConfig.defaultBlockSamples, blockDepth: Int = SearchConfig.defaultBlockDepth,
                mcts: Bool = false, iterations: Int = SearchConfig.defaultIterations, exploration: Double = SearchConfig.defaultExploration, treeDepth: Int = SearchConfig.defaultTreeDepth, worlds: Int = SearchConfig.defaultWorlds) {
        self.samples = samples
        self.depth = depth
        self.shortlist = shortlist
        self.opponentBudget = opponentBudget
        self.maxSteps = maxSteps
        self.bluff = bluff
        self.legacy = legacy
        self.isSimulatedOpponent = isSimulatedOpponent
        self.blockLookahead = blockLookahead
        self.blockSamples = blockSamples
        self.blockDepth = blockDepth
        self.mcts = mcts
        self.iterations = iterations
        self.exploration = exploration
        self.treeDepth = treeDepth
        self.worlds = worlds
    }

    public static let defaultBluff = false
    public static let defaultBlockSamples = 4
    public static let defaultBlockDepth = 3
    public static let defaultIterations = 40
    public static let defaultExploration = 0.7
    public static let defaultTreeDepth = 6
    public static let defaultWorlds = 4

    public static let legacyBaseline = SearchConfig(opponentBudget: 0, bluff: false, legacy: true)

    func simulatedOpponent(playing rival: SearchConfig) -> SearchConfig {
        SearchConfig(samples: 1, depth: 0, shortlist: 0, opponentBudget: 0, maxSteps: opponentBudget, bluff: rival.bluff, legacy: rival.legacy, isSimulatedOpponent: true)
    }

    var modelsOpponent: Bool { !legacy && opponentBudget > 0 }
}

public struct Policy: Sendable, Hashable {
    public var search: Bool
    public var config: SearchConfig

    public init(search: Bool, config: SearchConfig = SearchConfig()) {
        self.search = search
        self.config = config
    }

    public static let greedy = Policy(search: false)

    public var legacy: Policy {
        var copy = self
        copy.config.opponentBudget = 0
        copy.config.bluff = false
        copy.config.legacy = true
        copy.config.blockLookahead = false
        copy.config.mcts = false
        return copy
    }
}
