public struct SearchConfig: Sendable, Hashable {
    public static let defaultDepth = 3
    public static let depthRange = 1...6
    static let planSteps = 2

    public var depth: Int
    var samples = 3
    var shortlist = 4
    var opponentBudget = 1
    var maxSteps = 18
    var blockSamples = 4
    var isSimulatedOpponent = false
    public var tweaks: AITweaks

    public init(depth: Int = SearchConfig.defaultDepth, tweaks: AITweaks = .standard) {
        self.depth = depth
        self.tweaks = tweaks
    }

    func simulatedOpponent() -> SearchConfig {
        var config = SearchConfig(depth: 0, tweaks: tweaks)
        config.samples = 1
        config.shortlist = 0
        config.opponentBudget = 0
        config.maxSteps = opponentBudget
        config.isSimulatedOpponent = true
        return config
    }

    var modelsOpponent: Bool { opponentBudget > 0 }
}

public struct Policy: Sendable, Hashable {
    var search: Bool
    public var config: SearchConfig

    public init(depth: Int = SearchConfig.defaultDepth, tweaks: AITweaks = .standard) {
        self.init(search: true, config: SearchConfig(depth: depth, tweaks: tweaks))
    }

    init(search: Bool, config: SearchConfig = SearchConfig()) {
        self.search = search
        self.config = config
    }

    public var depth: Int { config.depth }
    public var tweaks: AITweaks { config.tweaks }

    static let greedy = Policy(search: false)
}
