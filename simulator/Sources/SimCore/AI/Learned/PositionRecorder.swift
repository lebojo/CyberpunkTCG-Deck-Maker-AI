import Foundation

public struct PositionBatch: Sendable {
    public var rows = Data()
    public var positions = 0
    public var games = 0
    public var winsBySeat = [0, 0]
}

public enum PositionRecorder {
    public static var denseCount: Int { ValueEncoding.denseCount }
    public static var cardSlots: Int { ValueEncoding.cardSlots }
    public static var bagCount: Int { ValueEncoding.bagCount }
    public static var rowSize: Int { 16 + ValueEncoding.denseCount * 4 + ValueEncoding.cardSlots * 2 }

    public static var networkLoaded: Bool { ValueNetwork.shared != nil }

    public static func predict(dense: [Float], cards: [UInt16], catalogSize: Int) -> Double? {
        guard let network = ValueNetwork.shared, dense.count == ValueEncoding.denseCount else { return nil }
        let entries = cards.filter { $0 != UInt16.max }.map { Int32($0) }
        return dense.withUnsafeBufferPointer { denseBuffer in
            entries.withUnsafeBufferPointer { network.probability(dense: denseBuffer, cards: $0, catalogSize: catalogSize) }
        }
    }

    public static func benchmark(catalog: CardCatalog, decks: [DeckList], games: Int, repeats: Int) -> (heuristic: Double, learned: Double, calls: Int) {
        var heuristicTime = Duration.zero
        var learnedTime = Duration.zero
        var calls = 0
        var sink = 0.0
        let clock = ContinuousClock()
        for index in 0..<games {
            let (deckA, deckB) = pairing(game: index, deckCount: decks.count, seed: 99)
            var game = Game(catalog: catalog, decks: [decks[deckA], decks[deckB]], seed: UInt64(index), firstPlayer: index % 2, tracing: false, policies: [Policy(depth: 1), Policy(depth: 1)], human: nil)
            var learned = game
            learned.policies = SidePair(Policy(depth: 1, tweaks: [.fightShortlist, .heavierBoard, .learnedValue]), Policy(depth: 1, tweaks: [.fightShortlist, .heavierBoard, .learnedValue]))
            while !game.isOver {
                learned.players = game.players
                learned.turn = game.turn
                learned.active = game.active
                heuristicTime += clock.measure { for _ in 0..<repeats { sink += game.evaluate(0) + game.evaluate(1) } }
                learnedTime += clock.measure { for _ in 0..<repeats { sink += learned.evaluate(0) + learned.evaluate(1) } }
                calls += 2 * repeats
                game.playTurn()
            }
        }
        let nanos = { (duration: Duration) in Double(duration.components.seconds) * 1e9 + Double(duration.components.attoseconds) / 1e9 }
        return (nanos(heuristicTime) / Double(calls) + (sink == .infinity ? 1 : 0), nanos(learnedTime) / Double(calls), calls)
    }

    public static func pairing(game index: Int, deckCount: Int, seed: UInt64) -> (Int, Int) {
        var rng = SplitMix64(seed: seed ^ (UInt64(index) &* 0xD1B5_4A32_D192_ED03))
        return (Int.random(in: 0..<deckCount, using: &rng), Int.random(in: 0..<deckCount, using: &rng))
    }

    public static func record(catalog: CardCatalog, decks: [DeckList], games: Range<Int>, seed: UInt64, policies: [Policy], workers: Int) async -> PositionBatch {
        let chunk = max(1, games.count / (workers * 4))
        return await withTaskGroup(of: PositionBatch.self) { group in
            var start = games.lowerBound
            while start < games.upperBound {
                let range = start..<min(games.upperBound, start + chunk)
                group.addTask {
                    let local = catalog.isolatedCopy()
                    var batch = PositionBatch()
                    for index in range {
                        if Task.isCancelled { break }
                        recordGame(catalog: local, decks: decks, index: index, seed: seed, policies: policies, into: &batch)
                        await Task.yield()
                    }
                    return batch
                }
                start += chunk
            }
            var total = PositionBatch()
            for await part in group {
                total.rows.append(part.rows)
                total.positions += part.positions
                total.games += part.games
                total.winsBySeat[0] += part.winsBySeat[0]
                total.winsBySeat[1] += part.winsBySeat[1]
            }
            return total
        }
    }

    static func recordGame(catalog: CardCatalog, decks: [DeckList], index: Int, seed: UInt64, policies: [Policy], into batch: inout PositionBatch) {
        let (deckA, deckB) = pairing(game: index, deckCount: decks.count, seed: seed)
        var picker = SplitMix64(seed: seed &+ UInt64(index) &* 0x9E37_79B9_7F4A_7C15)
        let seats = [policies[Int.random(in: 0..<policies.count, using: &picker)], policies[Int.random(in: 0..<policies.count, using: &picker)]]
        var game = Game(catalog: catalog, decks: [decks[deckA], decks[deckB]], seed: picker.next(), firstPlayer: index % 2, tracing: false, policies: seats, human: nil)
        var snapshots: [(me: Int, heuristic: Float, dense: [Float], cards: [Int32])] = []
        while !game.isOver {
            for me in 0..<2 {
                let snapshot = game.valueSnapshot(for: me)
                snapshots.append((me, Float(game.evaluate(me)), snapshot.dense, snapshot.cards))
            }
            game.playTurn()
        }
        var labels = [Float(0.5), Float(0.5)]
        if case .win(let winner, _) = game.outcome {
            labels = [winner == 0 ? 1 : 0, winner == 1 ? 1 : 0]
            batch.winsBySeat[winner] += 1
        }
        let deckIndex = [deckA, deckB]
        for snapshot in snapshots {
            append(&batch.rows, UInt32(truncatingIfNeeded: index))
            append(&batch.rows, labels[snapshot.me].bitPattern)
            append(&batch.rows, UInt16(deckIndex[snapshot.me]))
            append(&batch.rows, UInt16(deckIndex[1 - snapshot.me]))
            append(&batch.rows, snapshot.heuristic.bitPattern)
            for value in snapshot.dense { append(&batch.rows, value.bitPattern) }
            for slot in 0..<ValueEncoding.cardSlots {
                append(&batch.rows, slot < snapshot.cards.count ? UInt16(snapshot.cards[slot]) : UInt16.max)
            }
        }
        batch.positions += snapshots.count
        batch.games += 1
    }

    static func append<T: FixedWidthInteger>(_ data: inout Data, _ value: T) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
}

extension Game {
    func valueSnapshot(for me: Int) -> (me: Int, dense: [Float], cards: [Int32]) {
        withUnsafeTemporaryAllocation(of: Float.self, capacity: ValueEncoding.denseCount) { dense in
            withUnsafeTemporaryAllocation(of: Int32.self, capacity: ValueEncoding.cardSlots) { cards in
                var writer = ValueFeatureWriter(dense: dense, cards: cards, catalogSize: catalog.count)
                writeValueFeatures(for: me, into: &writer)
                return (me, Array(dense), Array(cards[0..<writer.cardIndex]))
            }
        }
    }
}
