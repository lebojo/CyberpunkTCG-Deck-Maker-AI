import XCTest
@testable import SimCore

final class BlockLookaheadTests: XCTestCase {
    static let lookahead = Policy(search: true, config: SearchConfig.light(samples: 3, depth: 1, shortlist: 4, blockSamples: 2))

    func twoAttackersGame(defender policy: Policy) -> (game: Game, small: Int, big: Int, blocker: Int) {
        var game = Fixtures.game(active: 1, turn: 8)
        game.policies = SidePair(policy, Policy(search: false))
        let blocker = game.place("corpo-security", for: 0)
        game.setGigs([(4, 1), (6, 2), (8, 3), (10, 4)], for: 0)
        game.setGigs([(4, 2), (6, 3), (8, 5)], for: 1)
        let small = game.place("swordwise-huscle", for: 1)
        let big = game.place("modded-kusanagi", for: 1)
        game.players[1].field[game.unitIndex(1, big)!].bonusPower = 4
        game.players[0].fixer = []
        game.players[1].fixer = []
        return (game, small, big, blocker)
    }

    func testHeuristicChumpsTheFirstSmallAttack() {
        var (game, small, big, blocker) = twoAttackersGame(defender: Policy(search: false))
        XCTAssertEqual(game.stealCount(forPower: game.power(1, game.unit(1, small)!, attacking: true)), 1)
        XCTAssertEqual(game.stealCount(forPower: game.power(1, game.unit(1, big)!, attacking: true)), 2)
        game.performAttack(1, attackerUid: small, target: .gigs)
        XCTAssertEqual(game.unit(0, blocker)?.spent ?? true, true)
        XCTAssertEqual(game.players[0].combat.blocks, 1)
    }

    func testLookaheadKeepsTheBlockerForTheBiggerAttacker() {
        var (game, small, _, blocker) = twoAttackersGame(defender: BlockLookaheadTests.lookahead)
        game.performAttack(1, attackerUid: small, target: .gigs)
        XCTAssertEqual(game.unit(0, blocker)?.spent, false)
        XCTAssertEqual(game.players[0].gigs.count, 3)
        XCTAssertEqual(game.players[0].combat.blocks, 0)
    }

    func testLookaheadChumpsWhenTheStealWouldLoseTheGame() {
        var game = Fixtures.game(active: 1, turn: 10)
        game.policies = SidePair(BlockLookaheadTests.lookahead, Policy(search: false))
        let blocker = game.place("corpo-security", for: 0)
        game.setGigs([(4, 1), (6, 2)], for: 0)
        game.setGigs([(4, 1), (6, 2), (8, 3), (10, 4), (12, 5), (20, 6)], for: 1)
        let attacker = game.place("swordwise-huscle", for: 1)
        game.players[0].fixer = []
        game.players[1].fixer = []
        var declared = game
        declared.spendUnit(1, uid: attacker)
        let values = declared.blockOptionValues([nil, blocker], defender: 0, attacker: 1, attackerUid: attacker, target: .gigs)
        XCTAssertGreaterThan(values[1], values[0] + 1000)
        game.performAttack(1, attackerUid: attacker, target: .gigs)
        XCTAssertEqual(game.players[1].gigs.count, 6)
        XCTAssertEqual(game.players[0].combat.blocks, 1)
        XCTAssertEqual(game.players[0].combat.chumpBlocks, 1)
    }

    func testLookaheadIsDeterministic() {
        let (game, small, _, _) = twoAttackersGame(defender: BlockLookaheadTests.lookahead)
        var first = game
        var second = game
        first.performAttack(1, attackerUid: small, target: .gigs)
        second.performAttack(1, attackerUid: small, target: .gigs)
        XCTAssertEqual(first.players[0].gigs, second.players[0].gigs)
        XCTAssertEqual(first.players[0].field.map(\.spent), second.players[0].field.map(\.spent))
        XCTAssertEqual(first.rng.next(), second.rng.next())
    }

    func testOnlyRealSearchSeatsLookAhead() {
        var game = Fixtures.game()
        game.policies = SidePair(BlockLookaheadTests.lookahead, BlockLookaheadTests.lookahead)
        XCTAssertTrue(game.usesBlockLookahead(0))
        XCTAssertTrue(game.usesBlockLookahead(1))
        let simulated = game.simulatedPolicies(for: 0)
        XCTAssertFalse(simulated[0].search)
        XCTAssertTrue(simulated[1].search)
        game.policies = simulated
        XCTAssertFalse(game.usesBlockLookahead(0))
        XCTAssertFalse(game.usesBlockLookahead(1))
    }

    func testIdenticalBlockersAreEvaluatedOnce() {
        var game = Fixtures.game()
        let first = game.place("corpo-security", for: 0)
        game.place("corpo-security", for: 0)
        let other = game.place("la-llorona-ghost-of-the-past", for: 0)
        XCTAssertEqual(game.blockCandidates(defender: 0, target: .gigs), [first, other])
    }
}

final class OvertimeSearchTests: XCTestCase {
    func testFindsTheOvertimeWinningAttack() {
        var game = Fixtures.game(turn: 20)
        game.policies = SidePair(Policy(search: true, config: SearchConfig.light(samples: 2, depth: 1, shortlist: 3, blockSamples: 1)), Policy(search: false))
        game.overtime = true
        game.setGigs([(4, 1), (6, 2), (8, 3), (10, 4), (12, 5), (20, 6)], for: 0)
        game.setGigs([(4, 2), (6, 3)], for: 1)
        game.place("swordwise-huscle", for: 0)
        game.players[0].fixer = []
        game.players[1].fixer = []
        game.runMainPhase(0)
        guard case .win(let player, let reason) = game.outcome else { return XCTFail("la partie devrait être gagnée") }
        XCTAssertEqual(player, 0)
        XCTAssertEqual(reason, .gigsInOvertime)
    }
}

final class DuelReportTests: XCTestCase {
    func testDuelReportShowsCombatsPerGame() {
        var stats = DuelStats()
        var tally = CombatTally()
        tally.attacks = 4
        tally.blocks = 1
        for winner in [0, 0, 1, 0] { stats.add(GameSummary(winner: winner, reason: .gigsAtStart, turns: 10, firstPlayer: 0, mulligans: [false, false], combat: [tally, CombatTally()])) }
        let text = Report.duel(a: DeckList(name: "A", legends: [], main: []), b: DeckList(name: "B", legends: [], main: []), stats: stats)
        XCTAssertTrue(text.contains("combats par partie : A attaque 4.00, bloque 1.00"))
    }
}

final class GigTallyTests: XCTestCase {
    func testIncrementalSummaryMatchesFullRecount() {
        var rng = SplitMix64(seed: 17)
        for _ in 0..<300 {
            let count = Int.random(in: 0...9, using: &rng)
            let gigs = (0..<count).map { _ in Gig(sides: 20, value: Int.random(in: 1...20, using: &rng)) }
            guard let tally = GigTally(gigs) else { return XCTFail("valeurs valides refusées") }
            for index in gigs.indices {
                for value in 1...20 {
                    let full = GigSummary(gigs, replacing: index, with: value)
                    let fast = value == gigs[index].value ? tally.summary : tally.replacing(gigs[index].value, with: value)
                    XCTAssertEqual([fast.pairs, fast.distinct, fast.minCount, fast.sum], [full.pairs, full.distinct, full.minCount, full.sum])
                    XCTAssertEqual(fast.hasHigh, full.hasHigh)
                }
            }
        }
    }
}
