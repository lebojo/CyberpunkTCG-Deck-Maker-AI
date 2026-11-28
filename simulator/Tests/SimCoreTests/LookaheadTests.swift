import XCTest
@testable import SimCore

final class BlockLookaheadTests: XCTestCase {
    static let lookahead = Policy(search: true, config: SearchConfig(blockLookahead: true, blockSamples: 2, blockDepth: 1))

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
        var (game, small, big, blocker) = twoAttackersGame(defender: Policy(search: true))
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
        game.policies = SidePair(BlockLookaheadTests.lookahead, BlockLookaheadTests.lookahead.legacy)
        XCTAssertTrue(game.usesBlockLookahead(0))
        XCTAssertFalse(game.usesBlockLookahead(1))
        let simulated = game.simulatedPolicies(for: 0)
        XCTAssertFalse(simulated[0].search)
        game.policies = simulated
        XCTAssertFalse(game.usesBlockLookahead(0))
        XCTAssertFalse(SearchConfig(blockLookahead: true).simulatedOpponent(playing: SearchConfig(blockLookahead: true)).blockLookahead)
    }

    func testIdenticalBlockersAreEvaluatedOnce() {
        var game = Fixtures.game()
        let first = game.place("corpo-security", for: 0)
        game.place("corpo-security", for: 0)
        let other = game.place("la-llorona-ghost-of-the-past", for: 0)
        XCTAssertEqual(game.blockCandidates(defender: 0, target: .gigs), [first, other])
    }
}

final class MCTSTests: XCTestCase {
    static let mcts = Policy(search: true, config: SearchConfig(depth: 1, blockLookahead: true, blockSamples: 1, blockDepth: 1, mcts: true, iterations: 24))

    func testFindsTheOvertimeWinningAttack() {
        var game = Fixtures.game(turn: 20)
        game.policies = SidePair(MCTSTests.mcts, Policy(search: false))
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

    func testChoiceIsDeterministicForAGivenState() {
        var game = Fixtures.game(turn: 6)
        game.policies = SidePair(MCTSTests.mcts, Policy(search: true))
        game.place("swordwise-huscle", for: 0)
        game.place("la-llorona-ghost-of-the-past", for: 0)
        game.place("corpo-security", for: 1)
        game.setGigs([(4, 2), (6, 3)], for: 0)
        game.setGigs([(4, 1), (6, 2), (8, 3)], for: 1)
        game.players[0].eddiesReady = 3
        game.give(["la-llorona-ghost-of-the-past", "swordwise-huscle"], to: 0)
        let actions = game.candidateActions(0)
        var first = game
        var second = game
        let a = first.mctsChoice(0, rootActions: actions, config: MCTSTests.mcts.config)
        let b = second.mctsChoice(0, rootActions: actions, config: MCTSTests.mcts.config)
        XCTAssertNotNil(a)
        XCTAssertEqual(a, b)
    }

    func testWholeGameIsReproducibleWithASeed() {
        let deck = DeckList(name: "A", legends: ["dum-dum-maelstrom-triggerman", "river-ward-detective-on-the-hunt", "royce-psycho-on-the-edge"].map { Fixtures.id($0) },
                            main: Array(repeating: Fixtures.id("swordwise-huscle"), count: 14) + Array(repeating: Fixtures.id("la-llorona-ghost-of-the-past"), count: 14) + Array(repeating: Fixtures.id("floor-it"), count: 12))
        let policy = Policy(search: true, config: SearchConfig(depth: 1, maxSteps: 4, blockLookahead: true, blockSamples: 1, blockDepth: 1, mcts: true, iterations: 8))
        let old = Policy(search: true, config: SearchConfig(samples: 1, depth: 1, shortlist: 1, maxSteps: 3))
        let first = Simulator.playOne(catalog: Fixtures.catalog, decks: [deck, deck], index: 3, seed: 9, policies: [policy, old]).summary
        let second = Simulator.playOne(catalog: Fixtures.catalog.isolatedCopy(), decks: [deck, deck], index: 3, seed: 9, policies: [policy, old]).summary
        XCTAssertEqual(first.winner, second.winner)
        XCTAssertEqual(first.turns, second.turns)
        XCTAssertEqual(first.combat, second.combat)
    }

    func testRootChoiceUsesBackedUpValuesOfTrustedChildren() {
        var tree = MCTSTree()
        let attack = tree.addChild(to: 0, action: .attack(1, .gigs))
        let end = tree.addChild(to: 0, action: .endTurn)
        tree.backpropagate([0, attack], value: 100)
        tree.backpropagate([0, attack], value: 50)
        tree.backpropagate([0, end], value: 400)
        XCTAssertEqual(tree.nodes[attack].value, 75)
        XCTAssertEqual(tree.bestRootAction(among: [.endTurn, .attack(1, .gigs)]), .endTurn)
        XCTAssertEqual(tree.bestRootAction(among: [.endTurn, .attack(1, .gigs)], minimumVisits: 2), .attack(1, .gigs))
        XCTAssertEqual(tree.bestRootAction(among: [.endTurn], minimumVisits: 2), .endTurn)
        XCTAssertEqual(tree.bestRootAction(among: [.endTurn, .attack(1, .gigs)], prior: [.attack(1, .gigs): 1_000_000]), .attack(1, .gigs))
        XCTAssertEqual(MCTSTree.clamped(1_000_000), MCTSTree.valueClamp)
        XCTAssertEqual(MCTSTree.clamped(-1_000_000), -MCTSTree.valueClamp)
    }

    func testNodeValueIsTheBestTrustedContinuation() {
        var tree = MCTSTree()
        let play = tree.addChild(to: 0, action: .play(3, nil))
        tree.backpropagate([0, play], value: 10)
        let attack = tree.addChild(to: play, action: .attack(1, .gigs))
        tree.backpropagate([0, play, attack], value: 90)
        XCTAssertEqual(tree.nodes[play].value, 10)
        tree.backpropagate([0, play, attack], value: 70)
        XCTAssertEqual(tree.nodes[play].value, 80)
        XCTAssertEqual(tree.nodes[0].value, 80)
        let rerooted = tree.rerooted(at: play)
        XCTAssertEqual(rerooted.nodes.count, 2)
        XCTAssertEqual(rerooted.nodes[0].visits, 3)
        XCTAssertEqual(rerooted.child(of: 0, playing: .attack(1, .gigs)), 1)
        XCTAssertEqual(rerooted.nodes[1].value, 80)
    }
}

final class SeatSwapReportTests: XCTestCase {
    func testSummaryPoolsBothSeatAssignments() {
        var straight = DuelStats()
        var swapped = DuelStats()
        var tally = CombatTally()
        tally.attacks = 4
        tally.blocks = 1
        for winner in [0, 0, 1, 0] { straight.add(GameSummary(winner: winner, reason: .gigsAtStart, turns: 10, firstPlayer: 0, mulligans: [false, false], combat: [tally, CombatTally()])) }
        for winner in [1, 1, 0, nil] { swapped.add(GameSummary(winner: winner, reason: winner == nil ? .turnLimit : .gigsAtStart, turns: 10, firstPlayer: 1, mulligans: [false, false], combat: [tally, CombatTally()])) }
        let summary = Report.seatSwapSummary(straight: straight, swapped: swapped)
        XCTAssertEqual(summary.games, 8)
        XCTAssertEqual(summary.score, (3 + 1.5) / 8, accuracy: 1e-9)
        XCTAssertEqual(summary.combatFirst.attacks, 32)
        XCTAssertEqual(summary.combatFirst.blocks, 8)
        XCTAssertEqual(summary.combatSecond.blocks, 0)
        XCTAssertTrue(Report.duel(a: DeckList(name: "A", legends: [], main: []), b: DeckList(name: "B", legends: [], main: []), stats: straight).contains("combats par partie : A attaque 4.00, bloque 1.00"))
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
