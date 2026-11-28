import Foundation
import Observation
import SimCore
import SimRunner

@Observable
final class MatchModel {
    nonisolated static let humanSide = 0
    nonisolated static let aiSide = 1

    private(set) var snapshot: GameSnapshot?
    private(set) var pending: PendingDecision?
    private(set) var isPlaying = false
    private(set) var deckNames: [String] = []
    private var bridge: HumanSeatBridge?
    private var generation = UUID()
    private var lastMatch: (human: DeckEntry, ai: DeckEntry, setup: MatchSetup)?

    var canRematch: Bool { lastMatch != nil }

    var isWaitingForAI: Bool { isPlaying && pending == nil }

    var logLines: [String] {
        (snapshot?.log ?? []).map(Self.readable)
    }

    var recentLines: [String] {
        Array(logLines.suffix(4))
    }

    var availableActions: [PlayerAction] {
        if case .action(let actions) = pending { return actions }
        return []
    }

    func actions(for cardId: Int, in categories: Set<PlayerAction.Category>) -> [PlayerAction] {
        availableActions.filter { $0.cardId == cardId && categories.contains($0.category) }
    }

    func reactions(for cardId: Int) -> [ReactionOption] {
        guard case .reaction(_, _, let options) = pending else { return [] }
        return options.filter { $0.cardId == cardId }
    }

    func choose(_ action: PlayerAction) {
        answer(.action(action))
    }

    var sortedCategories: [PlayerAction.Category] {
        let actions = availableActions
        return PlayerAction.Category.allCases
            .filter { $0 != .endTurn }
            .sorted { first, second in
                let firstAvailable = actions.contains { $0.category == first }
                let secondAvailable = actions.contains { $0.category == second }
                if firstAvailable != secondAvailable { return firstAvailable }
                return first.rawValue < second.rawValue
            }
    }

    func action(dropping drag: BoardDrag, on zone: DropZone) -> PlayerAction? {
        let actions = availableActions
        for intent in zone.intents(for: drag) {
            if let action = actions.first(where: { $0.intent == intent }) { return action }
        }
        return nil
    }

    func drop(_ drag: BoardDrag, on zone: DropZone) {
        guard let action = action(dropping: drag, on: zone) else { return }
        choose(action)
    }

    func validZones(for drag: BoardDrag, among zones: [DropZone]) -> Set<DropZone> {
        Set(zones.filter { action(dropping: drag, on: $0) != nil })
    }

    func canDrag(_ drag: BoardDrag) -> Bool {
        availableActions.contains { action in
            switch (drag, action.intent) {
            case (.hand(let id), .play(let cardId, _)): id == cardId
            case (.hand(let id), .ability(let cardId, true, _)): id == cardId
            case (.unit(let uid), .attack(let attacker, _)): uid == attacker
            case (.legend(let slot), .goSolo(let legendSlot)): slot == legendSlot
            default: false
            }
        }
    }

    private func aiPolicy(_ setup: MatchSetup) -> Policy {
        var options = SimulationOptions()
        options.bluff = setup.bluff && setup.ai != .greedy
        var policy = options.seatPolicy(setup.ai)
        if setup.ai == .search { policy.config.blockLookahead = setup.blockLookahead }
        return policy
    }

    func start(human: DeckEntry, ai: DeckEntry, setup: MatchSetup, catalog: CardCatalog) {
        quit()
        lastMatch = (human, ai, setup)
        let decks = [human.deck, ai.deck]
        let policy = aiPolicy(setup)
        let first = firstPlayer(setup.first)
        let seed = UInt64.random(in: 0...UInt64.max)
        deckNames = decks.map(\.name)
        snapshot = nil
        pending = nil
        isPlaying = true
        let current = UUID()
        generation = current
        let bridge = HumanSeatBridge { [weak self] event in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.receive(event, generation: current) }
            }
        }
        self.bridge = bridge
        let thread = Thread {
            let final = InteractiveGame.play(catalog: catalog, decks: decks, humanSide: Self.humanSide, seed: seed, firstPlayer: first,
                                             policies: [policy, policy], controller: bridge)
            bridge.finish(final)
        }
        thread.stackSize = 16 << 20
        thread.qualityOfService = .userInitiated
        thread.start()
    }

    func rematch(catalog: CardCatalog) {
        guard let lastMatch else { return }
        start(human: lastMatch.human, ai: lastMatch.ai, setup: lastMatch.setup, catalog: catalog)
    }

    func answer(_ answer: DecisionAnswer) {
        guard pending != nil else { return }
        pending = nil
        bridge?.answer(answer)
    }

    func quit() {
        bridge?.abandon()
        bridge = nil
        pending = nil
        isPlaying = false
    }

    func reset() {
        snapshot = nil
        deckNames = []
    }

    private func firstPlayer(_ choice: FirstPlayerChoice) -> Int {
        switch choice {
        case .random: Int.random(in: 0...1)
        case .human: Self.humanSide
        case .ai: Self.aiSide
        }
    }

    private func receive(_ event: MatchEvent, generation origin: UUID) {
        guard origin == generation, bridge != nil else { return }
        switch event {
        case .update(let state):
            snapshot = state
        case .decision(let state, let decision):
            snapshot = state
            pending = decision
        case .finished(let state):
            snapshot = state
            pending = nil
            isPlaying = false
        }
    }

    static func readable(_ line: String) -> String {
        line.replacingOccurrences(of: "P\(humanSide) ", with: "Vous : ")
            .replacingOccurrences(of: "P\(aiSide) ", with: "IA : ")
            .replacingOccurrences(of: "P\(humanSide):", with: "Vous :")
            .replacingOccurrences(of: "P\(aiSide):", with: "IA :")
    }
}
