import Foundation
import os
import SimCore

nonisolated struct BridgeState: Sendable {
    var abandoned = false
    var answer: DecisionAnswer?
}

nonisolated final class HumanSeatBridge: SeatController {
    private let state = OSAllocatedUnfairLock(initialState: BridgeState())
    private let signal = DispatchSemaphore(value: 0)
    private let emit: @Sendable (MatchEvent) -> Void

    static let rivalStepDelay: TimeInterval = 0.45

    init(emit: @escaping @Sendable (MatchEvent) -> Void) {
        self.emit = emit
    }

    var isAbandoned: Bool {
        state.withLock { $0.abandoned }
    }

    func keepOpeningHand(_ state: GameSnapshot) -> Bool {
        if case .keep(let keep) = ask(state, .mulligan) { return keep }
        return true
    }

    func chooseGigDie(_ state: GameSnapshot, options: [Int]) -> Int {
        if case .die(let sides) = ask(state, .gigDie(options)) { return sides }
        return options[options.count - 1]
    }

    func chooseAction(_ state: GameSnapshot, actions: [PlayerAction]) -> PlayerAction {
        if case .action(let action) = ask(state, .action(actions)) { return action }
        return actions.first(where: \.endsTurn) ?? actions[actions.count - 1]
    }

    func chooseReaction(_ state: GameSnapshot, attack: IncomingAttack, stage: ReactionStage, options: [ReactionOption]) -> ReactionOption {
        if case .reaction(let option) = ask(state, .reaction(attack, stage, options)) { return option }
        return options[0]
    }

    func chooseStolenGig(_ state: GameSnapshot, gigs: [Gig], remaining: Int) -> Int {
        if case .gig(let index) = ask(state, .stealGig(gigs, remaining: remaining)) { return index }
        return 0
    }

    func gameDidUpdate(_ state: GameSnapshot) {
        emit(.update(state))
        if state.active != state.viewer, !state.isOver, !isAbandoned {
            Thread.sleep(forTimeInterval: Self.rivalStepDelay)
        }
    }

    func finish(_ state: GameSnapshot) {
        emit(.finished(state))
    }

    func answer(_ answer: DecisionAnswer) {
        state.withLock { $0.answer = answer }
        signal.signal()
    }

    func abandon() {
        state.withLock { $0.abandoned = true }
        signal.signal()
    }

    private func ask(_ snapshot: GameSnapshot, _ decision: PendingDecision) -> DecisionAnswer? {
        guard !isAbandoned else { return nil }
        emit(.decision(snapshot, decision))
        signal.wait()
        return state.withLock { current in
            let answer = current.answer
            current.answer = nil
            return answer
        }
    }
}
