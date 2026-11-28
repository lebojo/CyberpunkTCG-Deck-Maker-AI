import SimCore
import SimRunner

nonisolated enum PendingDecision: Sendable {
    case mulligan
    case gigDie([Int])
    case action([PlayerAction])
    case reaction(IncomingAttack, ReactionStage, [ReactionOption])
    case stealGig([Gig], remaining: Int)
}

nonisolated enum DecisionAnswer: Sendable {
    case keep(Bool)
    case die(Int)
    case action(PlayerAction)
    case reaction(ReactionOption)
    case gig(Int)
}

nonisolated enum MatchEvent: Sendable {
    case update(GameSnapshot)
    case decision(GameSnapshot, PendingDecision)
    case finished(GameSnapshot)
}

enum FirstPlayerChoice: String, CaseIterable, Identifiable {
    case random
    case human
    case ai

    var id: Self { self }

    var title: String {
        switch self {
        case .random: "Au hasard"
        case .human: "Moi"
        case .ai: "L'IA"
        }
    }
}

struct MatchSetup {
    let ai: SeatAI
    let blockLookahead: Bool
    let bluff: Bool
    let first: FirstPlayerChoice
}
