import Foundation
import SimCore

public struct SimulationOptions: Sendable, Equatable {
    public var deckPaths: [String] = []
    public var games = 2000
    public var seed: UInt64 = 42
    public var trace = false
    public var tournaments = 0
    public var bestOf = 3
    public var markdownPath: String?
    public var jsonPath: String?
    public var depth = SearchConfig.defaultDepth
    public var workers = ProcessInfo.processInfo.activeProcessorCount
    public var coverage = false
    public var live = true
    public var cardStats = false
    public var gauntlet = false
    public var improve = false
    public var tweaksA: AITweaks = .standard
    public var tweaksB: AITweaks = .standard

    public static let improveGames = 20

    public init() {}

    public var policy: Policy { Policy(depth: depth, tweaks: tweaksA) }
    public var policyB: Policy { Policy(depth: depth, tweaks: tweaksB) }
    public var isSymmetric: Bool { tweaksA == tweaksB }
}
