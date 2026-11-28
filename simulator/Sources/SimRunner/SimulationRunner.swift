import Foundation
import SimCore

public enum SimulationKind: Sendable, Equatable {
    case trace
    case tournament
    case seatSwap
    case duel
    case gauntlet
    case matrix
}

public enum SimulationResult: Sendable {
    case trace(lines: [String], conclusion: String)
    case tournament(stats: TournamentStats, bestOf: Int)
    case seatSwap(labels: [String], straight: DuelStats, swapped: DuelStats)
    case duel(DuelStats)
    case gauntlet(duels: [DuelStats])
    case matrix(scores: [[Double?]])
}

public struct DeckCardStats: Sendable {
    public let deck: DeckList
    public let stats: CardUsageStats
}

public struct SimulationReport: Sendable {
    public let decks: [DeckList]
    public let text: String
    public let markdown: String?
    public let result: SimulationResult
    public let cardStats: [DeckCardStats]
}

public struct SimulationRunner: Sendable {
    public let options: SimulationOptions
    public let decks: [DeckList]
    public let catalog: CardCatalog

    public init(options: SimulationOptions, decks: [DeckList], catalog: CardCatalog) {
        self.options = options
        self.decks = decks
        self.catalog = catalog
    }

    public var kind: SimulationKind {
        if options.trace { return .trace }
        if options.tournaments > 0 { return .tournament }
        if decks.count == 2 { return options.swapSeats ? .seatSwap : .duel }
        return options.gauntlet ? .gauntlet : .matrix
    }

    var seats: [Policy] { options.seatPolicies }

    var names: [String] { decks.map(\.name) }

    var pairs: [(Int, Int)] {
        if kind == .gauntlet { return decks.indices.dropFirst().map { (0, $0) } }
        return decks.indices.flatMap { i in decks.indices.filter { i < $0 }.map { (i, $0) } }
    }

    public func makeTracker() -> ProgressTracker? {
        switch kind {
        case .trace:
            return nil
        case .tournament:
            return ProgressTracker(mode: .tournament(count: options.tournaments), deckNames: names)
        case .seatSwap:
            return ProgressTracker(mode: .duel(games: options.games * 2), deckNames: seats.map { "IA \(Report.policyLabel($0))" })
        case .duel:
            return ProgressTracker(mode: .duel(games: options.games), deckNames: names)
        case .gauntlet, .matrix:
            return ProgressTracker(mode: .matrix(duels: pairs.count, gamesPerDuel: options.games), deckNames: names)
        }
    }

    public func run(tracker: ProgressTracker?) async throws -> SimulationReport {
        let report: SimulationReport
        switch kind {
        case .trace: report = runTrace()
        case .tournament: report = await runTournament(tracker: tracker)
        case .seatSwap: report = await runSeatSwap(tracker: tracker)
        case .duel: report = await runDuel(tracker: tracker)
        case .gauntlet, .matrix: report = try await runPairs(tracker: tracker)
        }
        try Task.checkCancellation()
        return report
    }

    func runTrace() -> SimulationReport {
        let result = Simulator.playOne(catalog: catalog, decks: Array(decks.prefix(2)), index: 0, seed: options.seed, policies: seats, tracing: true)
        let conclusion = "\nRésultat : \(result.summary.winner.map { "victoire de \(decks[$0].name)" } ?? "égalité") en \(result.summary.turns) tours"
        let text = [result.trace.joined(separator: "\n"), conclusion].joined(separator: "\n")
        return SimulationReport(decks: decks, text: text, markdown: nil, result: .trace(lines: result.trace, conclusion: conclusion), cardStats: [])
    }

    func runTournament(tracker: ProgressTracker?) async -> SimulationReport {
        let stats = await Tournament.run(catalog: catalog, decks: decks, count: options.tournaments, bestOf: options.bestOf, seed: options.seed, workers: options.workers, policies: seats, progress: tracker)
        return SimulationReport(decks: decks,
                                text: Report.tournament(decks: decks, stats: stats, bestOf: options.bestOf),
                                markdown: Report.tournamentMarkdown(decks: decks, stats: stats, bestOf: options.bestOf),
                                result: .tournament(stats: stats, bestOf: options.bestOf),
                                cardStats: [])
    }

    func runSeatSwap(tracker: ProgressTracker?) async -> SimulationReport {
        let labels = seats.map(Report.policyLabel)
        let progress = tracker.map { DuelProgress(tracker: $0, a: 0, b: 1) }
        let straight = await Simulator.duel(catalog: catalog, a: decks[0], b: decks[1], games: options.games, seed: options.seed, workers: options.workers, policies: seats, progress: progress)
        let swapped = await Simulator.duel(catalog: catalog, a: decks[1], b: decks[0], games: options.games, seed: Simulator.swappedSeed(options.seed), workers: options.workers, policies: seats, progress: progress)
        return SimulationReport(decks: decks,
                                text: Report.seatSwap(a: decks[0], b: decks[1], labels: labels, straight: straight, swapped: swapped),
                                markdown: Report.seatSwapMarkdown(a: decks[0], b: decks[1], labels: labels, straight: straight, swapped: swapped),
                                result: .seatSwap(labels: labels, straight: straight, swapped: swapped),
                                cardStats: [])
    }

    func runDuel(tracker: ProgressTracker?) async -> SimulationReport {
        let progress = tracker.map { DuelProgress(tracker: $0, a: 0, b: 1) }
        let stats = await Simulator.duel(catalog: catalog, a: decks[0], b: decks[1], games: options.games, seed: options.seed, workers: options.workers, policies: seats, progress: progress)
        let cards = options.cardStats ? [DeckCardStats(deck: decks[0], stats: stats.cardsA), DeckCardStats(deck: decks[1], stats: stats.cardsB)] : []
        return report(text: Report.duel(a: decks[0], b: decks[1], stats: stats),
                      markdown: Report.duelMarkdown(a: decks[0], b: decks[1], stats: stats),
                      result: .duel(stats),
                      cards: cards)
    }

    func runPairs(tracker: ProgressTracker?) async throws -> SimulationReport {
        var scores = Array(repeating: Array<Double?>(repeating: nil, count: decks.count), count: decks.count)
        var duels: [DuelStats] = []
        var cards = Array(repeating: CardUsageStats(), count: decks.count)
        for (i, j) in pairs {
            try Task.checkCancellation()
            tracker?.beginDuel(a: i, b: j)
            let progress = tracker.map { DuelProgress(tracker: $0, a: i, b: j) }
            let stats = await Simulator.duel(catalog: catalog, a: decks[i], b: decks[j], games: options.games, seed: options.seed, workers: options.workers, policies: seats, progress: progress)
            tracker?.finishDuel(a: i, b: j, scoreA: stats.scoreA)
            scores[i][j] = stats.scoreA
            scores[j][i] = 1 - stats.scoreA
            duels.append(stats)
            cards[i].merge(stats.cardsA)
            cards[j].merge(stats.cardsB)
        }
        let gauntlet = kind == .gauntlet
        let indices = options.cardStats ? (gauntlet ? [0] : Array(decks.indices)) : []
        let cardStats = indices.map { DeckCardStats(deck: decks[$0], stats: cards[$0]) }
        if gauntlet {
            return report(text: Report.gauntlet(decks: decks, duels: duels), markdown: Report.gauntletMarkdown(decks: decks, duels: duels), result: .gauntlet(duels: duels), cards: cardStats)
        }
        return report(text: Report.matrix(decks: decks, scores: scores), markdown: Report.matrixMarkdown(decks: decks, scores: scores), result: .matrix(scores: scores), cards: cardStats)
    }

    func report(text: String, markdown: String, result: SimulationResult, cards: [DeckCardStats]) -> SimulationReport {
        var textParts = [text]
        var markdownText = markdown
        for entry in cards {
            textParts.append("\n" + CardUsageReport.text(deck: entry.deck, stats: entry.stats, catalog: catalog))
            markdownText += "\n" + CardUsageReport.markdown(deck: entry.deck, stats: entry.stats, catalog: catalog)
        }
        return SimulationReport(decks: decks, text: textParts.joined(separator: "\n"), markdown: markdownText, result: result, cardStats: cards)
    }
}
