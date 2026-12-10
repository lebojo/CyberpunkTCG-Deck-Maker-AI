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
    var testedDeckId: DeckEntry.ID?
    var improveGames = SimulationOptions.improveGames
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

    func summary(deckCount: Int) -> String {
        if mode == .improve { return "\(max(0, deckCount - 1)) adversaires · \(improveGames) parties par adversaire" }
        let games = mode == .tournament ? "\(tournamentCount) tournois BO\(options.bestOf)" : mode == .trace ? "1 partie détaillée" : "\(options.games) parties par duel"
        return "\(deckCount) decks · \(games)"
    }

    func decks(in library: DeckLibrary) -> [DeckEntry] {
        guard mode == .improve else { return deckIds.compactMap(library.entry) }
        guard let tested = testedDeckId.flatMap(library.entry) else { return [] }
        return [tested] + library.entries.filter { $0.isValid && $0.id != tested.id }
    }

    var effectiveOptions: SimulationOptions {
        var result = options
        result.trace = mode == .trace
        result.gauntlet = mode == .gauntlet
        result.improve = mode == .improve
        if mode == .improve { result.games = improveGames }
        result.tournaments = mode == .tournament ? tournamentCount : 0
        result.cardStats = options.cardStats && (mode == .standard || mode == .gauntlet)
        result.live = false
        return result
    }

    func validationMessage(decks: [DeckEntry]) -> String? {
        if mode == .improve && decks.isEmpty { return "Choisir le deck à tester." }
        guard decks.count >= 2 else { return mode == .improve ? "Aucun adversaire valide dans la bibliothèque." : "Choisir au moins 2 decks." }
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
