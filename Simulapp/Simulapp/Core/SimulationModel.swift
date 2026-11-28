import Foundation
import Observation
import SimCore
import SimRunner

@Observable
final class SimulationModel {
    enum Status {
        case idle
        case running
        case finished(SimulationReport)
        case failed(String)
    }

    var options = SimulationOptions()
    var deckIds: [DeckEntry.ID] = []
    var mode = RunMode.standard
    var tournamentCount = 1000
    var secondSeat = SecondSeatChoice.same
    var blockLookahead = BlockLookaheadChoice.automatic
    var bluffOnFirstSeatOnly = false
    private(set) var status = Status.idle
    private(set) var progress: ProgressSnapshot?
    private var runTask: Task<Void, Never>?

    var isRunning: Bool {
        if case .running = status { return true }
        return false
    }

    var report: SimulationReport? {
        if case .finished(let report) = status { return report }
        return nil
    }

    var summary: String {
        let games = mode == .tournament ? "\(tournamentCount) tournois BO\(options.bestOf)" : mode == .trace ? "1 partie détaillée" : "\(options.games) parties par duel"
        return "\(deckIds.count) decks · \(games) · IA \(options.ai.title)"
    }

    var effectiveOptions: SimulationOptions {
        var result = options
        result.trace = mode == .trace
        result.gauntlet = mode == .gauntlet
        result.tournaments = mode == .tournament ? tournamentCount : 0
        result.secondSeat = secondSeat.seat
        result.blockLookahead = blockLookahead.value
        result.bluffSeats = bluffOnFirstSeatOnly ? .firstOnly : .both
        result.bluffExplicit = options.bluff
        result.swapSeats = options.swapSeats && mode == .standard && deckIds.count == 2
        result.cardStats = options.cardStats && (mode == .standard || mode == .gauntlet)
        result.live = false
        return result
    }

    func validationMessage(decks: [DeckEntry]) -> String? {
        guard decks.count >= 2 else { return "Choisir au moins 2 decks." }
        if let invalid = DeckList.validationError(for: decks.map(\.deck)) { return invalid }
        do {
            try OptionParser.validateCombinations(effectiveOptions, deckCount: decks.count)
        } catch {
            return String(describing: error)
        }
        return nil
    }

    func start(decks: [DeckEntry], catalog: CardCatalog) {
        guard !isRunning, validationMessage(decks: decks) == nil else { return }
        let runner = SimulationRunner(options: effectiveOptions, decks: decks.map(\.deck), catalog: catalog)
        let tracker = runner.makeTracker()
        status = .running
        progress = tracker?.snapshot()
        runTask = Task {
            let work = Task.detached(priority: .userInitiated) { try await runner.run(tracker: tracker) }
            let polling = Task {
                while !Task.isCancelled {
                    progress = tracker?.snapshot()
                    try? await Task.sleep(for: .milliseconds(300))
                }
            }
            let result = await withTaskCancellationHandler {
                await work.result
            } onCancel: {
                work.cancel()
            }
            polling.cancel()
            progress = tracker?.snapshot()
            switch result {
            case .success(let report): status = .finished(report)
            case .failure(let error): status = error is CancellationError ? .idle : .failed(String(describing: error))
            }
        }
    }

    func cancel() {
        runTask?.cancel()
    }
}
