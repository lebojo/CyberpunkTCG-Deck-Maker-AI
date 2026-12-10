import XCTest
@testable import SimCore
@testable import SimRunner

final class DeckCheckupTests: XCTestCase {
    func legends(_ color: CardColor, _ count: Int) -> [Int] {
        Array(Fixtures.catalog.data.indices.filter { Fixtures.catalog.data[$0].kind == .legend && Fixtures.catalog.data[$0].color == color }.prefix(count))
    }

    func testColorCodePutsTheDoubledColorFirstThenYellowRedBlueGreen() {
        let catalog = Fixtures.catalog
        XCTAssertEqual(DeckCheckup.colorCode(of: DeckList(name: "a", legends: legends(.yellow, 1) + legends(.green, 2), main: []), catalog: catalog), "GGY")
        XCTAssertEqual(DeckCheckup.colorCode(of: DeckList(name: "b", legends: legends(.green, 1) + legends(.blue, 1) + legends(.red, 1), main: []), catalog: catalog), "RBG")
    }

    func testCallRecordsItsImpactOnlyInTheMeasuredGame() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge"], []])
        var measured = game
        measured.measuresLegendImpact = true
        measured.callLegend(0, 0, free: true)
        game.callLegend(0, 0, free: true)
        XCTAssertEqual(measured.players[0].usage.legendActions.map(\.kind), [.call])
        XCTAssertNotNil(measured.players[0].usage.legendActions.first?.impact)
        XCTAssertEqual(game.players[0].usage.legendActions.count, 1)
        XCTAssertNil(game.players[0].usage.legendActions.first?.impact)
    }

    func testEarlyDrawsFeedCardAndPairTallies() {
        var game = Fixtures.game(decks: [Array(repeating: "corpo-security", count: 8) + ["swordwise-huscle", "modded-kusanagi"], []])
        game.draw(0, 10)
        var stats = CardUsageStats()
        stats.add(game.players[0].usage, score: 1)
        let swordwise = Fixtures.id("swordwise-huscle")
        let kusanagi = Fixtures.id("modded-kusanagi")
        XCTAssertEqual(stats.line(swordwise).early.games, 1)
        XCTAssertEqual(stats.pair(kusanagi, swordwise).games, 1)
        XCTAssertEqual(stats.pair(swordwise, Fixtures.id("corpo-security")).score, 1)
    }

    func stratum(score: Double, counts: [Int]) -> CardUsageStats {
        var stats = CardUsageStats()
        for (cell, count) in counts.enumerated() {
            var usage = CardUsage()
            if cell == 0 || cell == 1 { usage.early.insert(1) }
            if cell == 0 || cell == 2 { usage.early.insert(2) }
            for _ in 0..<count { stats.add(usage, score: score) }
        }
        return stats
    }

    func testOpponentMixDoesNotCreateFakeEffects() {
        let strong = stratum(score: 0.9, counts: [50, 20, 20, 10])
        let weak = stratum(score: 0.1, counts: [10, 20, 20, 50])
        let effects = WithinOpponentEffects(strata: [strong, weak])
        XCTAssertEqual(effects.cardEffect(1) ?? 1, 0, accuracy: 1e-9)
        XCTAssertEqual(effects.interaction(1, 2)?.effect ?? 1, 0, accuracy: 1e-9)
        var pooled = strong
        pooled.merge(weak)
        XCTAssertGreaterThan(pooled.pair(1, 2).winRate ?? 0, 0.7)
    }

    func testCheckupShufflesDifferentlyAgainstEachOpponent() {
        var options = SimulationOptions()
        options.improve = true
        let checkup = SimulationRunner(options: options, decks: [], catalog: Fixtures.catalog)
        XCTAssertNotEqual(checkup.duelSeed(1), checkup.duelSeed(2))
        options.improve = false
        let matrix = SimulationRunner(options: options, decks: [], catalog: Fixtures.catalog)
        XCTAssertEqual(matrix.duelSeed(1), matrix.duelSeed(2))
    }
}
