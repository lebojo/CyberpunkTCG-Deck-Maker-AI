import Foundation
import XCTest
@testable import SimCore
@testable import SimRunner

final class ScriptedController: SeatController, @unchecked Sendable {
    var isAbandoned = false
    var mulliganAsked = 0
    var actionsAsked = 0
    var blocksAsked = 0
    var updates = 0
    var lastState: GameSnapshot?
    var rng = SplitMix64(seed: 99)

    func keepOpeningHand(_ state: GameSnapshot) -> Bool {
        mulliganAsked += 1
        XCTAssertEqual(state.me.hand.count, 6)
        XCTAssertTrue(state.rival.hand.isEmpty)
        return true
    }

    var diceAsked = 0

    func chooseGigDie(_ state: GameSnapshot, options: [Int]) -> Int {
        diceAsked += 1
        XCTAssertFalse(options.contains(20) && options.count > 1)
        return options.first!
    }

    func chooseAction(_ state: GameSnapshot, actions: [PlayerAction]) -> PlayerAction {
        actionsAsked += 1
        lastState = state
        XCTAssertEqual(actions.last?.category, .endTurn)
        let playable = actions.filter { $0.category != .endTurn }
        guard !playable.isEmpty, actionsAsked % 7 != 0 else { return actions.last! }
        return playable[Int.random(in: 0..<playable.count, using: &rng)]
    }

    var reactionScript: [ReactionOption.Category] = []
    var stealPicks: [[Gig]] = []

    func chooseReaction(_ state: GameSnapshot, attack: IncomingAttack, stage: ReactionStage, options: [ReactionOption]) -> ReactionOption {
        blocksAsked += 1
        XCTAssertEqual(options.first?.category, .pass)
        if !reactionScript.isEmpty, let scripted = options.first(where: { $0.category == reactionScript[0] }) {
            reactionScript.removeFirst()
            return scripted
        }
        return options.last(where: \.closesWindow)!
    }

    func chooseStolenGig(_ state: GameSnapshot, gigs: [Gig], remaining: Int) -> Int {
        stealPicks.append(gigs)
        return gigs.indices.min { gigs[$0].value < gigs[$1].value }!
    }

    func gameDidUpdate(_ state: GameSnapshot) {
        if let previous = lastState { XCTAssertGreaterThanOrEqual(state.log.count, previous.log.count) }
        updates += 1
        lastState = state
    }
}

final class InteractiveTests: XCTestCase {
    static let decksFolder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../Regression/decks").standardized

    func regressionDecks() throws -> [DeckList] {
        try ["Meta1_DumDum_RiverWard_Royce_RYY.txt", "Meta3_Goro_Saburo_Yorinobu_GGR.txt"].map {
            try DeckList.load(path: Self.decksFolder.appendingPathComponent($0).path, catalog: Fixtures.catalog)
        }
    }

    func testHumanSeatPlaysAWholeGameAgainstTheAI() throws {
        let controller = ScriptedController()
        let final = InteractiveGame.play(catalog: Fixtures.catalog, decks: try regressionDecks(), humanSide: 0, seed: 3, firstPlayer: 0,
                                         policy: .greedy, controller: controller)
        XCTAssertTrue(final.isOver)
        XCTAssertEqual(controller.mulliganAsked, 1)
        XCTAssertGreaterThan(controller.actionsAsked, 3)
        XCTAssertGreaterThan(controller.updates, 2)
        XCTAssertGreaterThan(controller.diceAsked, 0)
        XCTAssertTrue(final.me.gigs.contains { $0.sides == 4 } || final.rival.gigs.contains { $0.sides == 4 })
        XCTAssertFalse(final.log.isEmpty)
        XCTAssertTrue(final.rival.legends.allSatisfy { $0.faceUp || $0.cardId == nil })
    }

    func testSearchAIDoesNotConsultTheHumanDuringItsSimulations() throws {
        let controller = ScriptedController()
        let ai = Policy(search: true, config: SearchConfig.light(samples: 1, depth: 1, shortlist: 2, blockSamples: 1))
        let final = InteractiveGame.play(catalog: Fixtures.catalog, decks: try regressionDecks(), humanSide: 1, seed: 8, firstPlayer: 0,
                                         policy: ai, controller: controller)
        XCTAssertTrue(final.isOver)
        XCTAssertEqual(final.viewer, 1)
        XCTAssertLessThanOrEqual(controller.actionsAsked, 40 * 30)
    }

    func testAbandonedGameStops() throws {
        let controller = ScriptedController()
        controller.isAbandoned = true
        let final = InteractiveGame.play(catalog: Fixtures.catalog, decks: try regressionDecks(), humanSide: 0, seed: 1, firstPlayer: 1,
                                         policy: .greedy, controller: controller)
        XCTAssertFalse(final.isOver)
        XCTAssertEqual(controller.actionsAsked, 0)
    }

    func testHumanActionsListEveryLegalMove() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge"], []])
        game.policyStore = PolicyStore(game.policyStore.pair, human: HumanSeat(side: 0, controller: ScriptedController()))
        game.place("psycho-squad", for: 0)
        game.place("corpo-security", for: 1, ready: false)
        game.players[1].field[0].spent = true
        game.setGigs([(6, 3)], for: 1)
        game.give(["corpo-security", "mt0d12-flathead"], to: 0)
        game.players[0].eddiesReady = 5
        let categories = Set(game.humanActions(0).map(\.category))
        XCTAssertTrue(categories.isSuperset(of: [.play, .sell, .call, .attack, .endTurn]))
        XCTAssertEqual(game.humanActions(0).filter { $0.category == .attack }.count, 2)
    }

    func testProgressMovesBeforeTheFirstBatchOfSixteenGames() throws {
        var options = try OptionParser.parse(["a.txt", "b.txt", "c.txt", "--gauntlet", "--games", "400", "--seed", "4"])
        options.workers = 2
        let decks = try regressionDecks()
        let runner = SimulationRunner(options: options, decks: [decks[0], decks[1], decks[0]], catalog: Fixtures.catalog)
        let tracker = try XCTUnwrap(runner.makeTracker())
        let work = Task.detached { try await runner.run(tracker: tracker) }
        defer { work.cancel() }
        let deadline = Date().addingTimeInterval(20)
        while tracker.snapshot().gamesDone == 0, Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        let snapshot = tracker.snapshot()
        XCTAssertGreaterThan(snapshot.gamesDone, 0)
        XCTAssertLessThan(snapshot.gamesDone, 16 * options.workers)
        XCTAssertGreaterThan(snapshot.fraction, 0)
    }

    func testRunnerMatchesTheCLIModes() throws {
        var options = try OptionParser.parse(["a.txt", "b.txt", "--depth", "1", "--games", "20", "--seed", "4", "--card-stats"])
        options.workers = 2
        let runner = SimulationRunner(options: options, decks: try regressionDecks(), catalog: Fixtures.catalog)
        XCTAssertEqual(runner.kind, .duel)
        let expectation = expectation(description: "run")
        let box = ReportBox()
        Task {
            box.report = try await runner.run(tracker: runner.makeTracker())
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 120)
        let report = try XCTUnwrap(box.report)
        guard case .duel(let stats) = report.result else { return XCTFail("duel attendu") }
        XCTAssertEqual(stats.games, 20)
        XCTAssertEqual(report.cardStats.count, 2)
        XCTAssertTrue(report.text.contains("Cartes de"))
        XCTAssertEqual(options.policy, Policy(depth: 1))
        XCTAssertThrowsError(try OptionParser.parse(["a.txt", "b.txt", "--ai", "greedy"]))
        XCTAssertThrowsError(try OptionParser.parse(["a.txt", "b.txt", "--depth", "0"]))
    }
}

final class ReportBox: @unchecked Sendable {
    var report: SimulationReport?
}

final class RulesFixesTests: XCTestCase {
    func testGigDieOptionsKeepTheD20ForLast() {
        var game = Fixtures.game()
        XCTAssertEqual(game.gigDieOptions(0), [4, 6, 8, 10, 12])
        game.players[0].fixer = [20]
        XCTAssertEqual(game.gigDieOptions(0), [20])
    }

    func testSearchAIChoosesAmongLegalGigDice() {
        var game = Fixtures.game()
        game.policies = SidePair(Policy(search: true, config: SearchConfig.light(samples: 1, depth: 3, shortlist: 4)), .greedy)
        let options = game.gigDieOptions(0)
        XCTAssertTrue(options.contains(game.chooseGigDie(0, options: options)))
    }

    func testHiddenLegendsStayHiddenFromTheirOwnerUntilOnlyOneRemains() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge", "t-bug-amateur-philosopher"], []])
        XCTAssertNil(game.snapshot(for: 0).me.legends[0].cardId)
        game.policyStore = PolicyStore(game.policyStore.pair, human: HumanSeat(side: 0, controller: ScriptedController()))
        game.players[0].eddiesReady = 3
        let calls = game.humanActions(0).filter { $0.category == .call }
        XCTAssertEqual(calls.count, 1)
        XCTAssertNil(calls[0].cardId)
        game.faceUp(0, slot: 0)
        XCTAssertNotNil(game.snapshot(for: 0).me.legends[1].cardId)
    }

    func testAttackTraceShowsAttackPower() {
        var game = Fixtures.game()
        game.tracing = true
        game.log = TraceLog()
        let uid = game.place("psycho-squad", for: 0)
        game.setGigs([(6, 3), (8, 2)], for: 1)
        game.performAttack(0, attackerUid: uid, target: .gigs)
        XCTAssertTrue(game.traceLines.contains { $0.contains("(power 6)") })
        XCTAssertEqual(game.players[0].gigs.count, 1)
    }
}

final class GoSoloRuleTests: XCTestCase {
    func testSixCostLegendGoesSoloOnSixthOwnTurnAfterSellingEveryTurn() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge", "t-bug-amateur-philosopher", "dum-dum-maelstrom-triggerman"], []], turn: 11)
        game.players[0].eddiesReady = 6
        XCTAssertEqual(game.snapshot(for: 0).round, 6)
        game.callLegend(0, 0, free: false)
        XCTAssertTrue(game.canGoSolo(0, slot: 0))
        XCTAssertTrue(game.humanActions(0).contains { $0.intent == .goSolo(slot: 0) })
        game.goSolo(0, slot: 0)
        XCTAssertEqual(game.players[0].field.count, 1)
    }

    func testRoundCountsEachPlayersTurnsTogether() {
        let rounds = (1...6).map { Fixtures.game(turn: $0).snapshot(for: 0).round }
        XCTAssertEqual(rounds, [1, 1, 2, 2, 3, 3])
    }

    func testOnlyFaceUpLegendsCanGoSolo() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge"], []])
        game.players[0].eddiesReady = 20
        game.setGigs([(6, 3)], for: 1)
        XCTAssertNil(game.goSoloValue(0, slot: 0))
        game.goSolo(0, slot: 0)
        XCTAssertTrue(game.players[0].field.isEmpty)
        game.faceUp(0, slot: 0)
        game.goSolo(0, slot: 0)
        XCTAssertEqual(game.players[0].field.count, 1)
    }

    func testGoSoloLegendSpendsItselfTowardItsOwnCost() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge"], []])
        game.players[0].eddiesReady = 5
        game.faceUp(0, slot: 0)
        XCTAssertTrue(game.canGoSolo(0, slot: 0))
        game.goSolo(0, slot: 0)
        XCTAssertEqual(game.players[0].eddiesReady, 0)
        XCTAssertTrue(game.players[0].legends.isEmpty)
        XCTAssertEqual(game.players[0].field.count, 1)
        XCTAssertFalse(game.players[0].field[0].spent)
        XCTAssertFalse(game.players[0].field[0].lagging)
    }

    func testGoSoloNeedsOneLessEddieThanItsCost() {
        var game = Fixtures.game(legends: [["royce-psycho-on-the-edge"], []])
        game.players[0].eddiesReady = 4
        game.faceUp(0, slot: 0)
        XCTAssertFalse(game.canGoSolo(0, slot: 0))
        game.goSolo(0, slot: 0)
        XCTAssertTrue(game.players[0].field.isEmpty)
        XCTAssertEqual(game.players[0].eddiesReady, 4)
        XCTAssertFalse(game.players[0].legends[0].spent)
    }
}

final class HumanReactionTests: XCTestCase {
    func humanGame(side: Int, controller: ScriptedController, legends: [[String]] = [[], []]) -> Game {
        var game = Fixtures.game(legends: legends, active: 1 - side)
        game.policyStore = PolicyStore(game.policyStore.pair, human: HumanSeat(side: side, controller: controller))
        return game
    }

    func testHumanChoosesWhichGigToSteal() {
        let controller = ScriptedController()
        var game = humanGame(side: 0, controller: controller)
        let uid = game.place("psycho-squad", for: 0)
        game.setGigs([(12, 11), (4, 1), (8, 7)], for: 1)
        game.performAttack(0, attackerUid: uid, target: .gigs)
        XCTAssertEqual(controller.stealPicks.count, 1)
        XCTAssertEqual(game.players[0].gigs, [Gig(sides: 4, value: 1)])
    }

    func testHumanCanCallALegendWhenAttacked() {
        let controller = ScriptedController()
        controller.reactionScript = [.call]
        var game = humanGame(side: 0, controller: controller, legends: [["royce-psycho-on-the-edge", "t-bug-amateur-philosopher"], []])
        game.players[0].flags.called = true
        game.players[0].eddiesReady = 2
        game.turn = 2
        let uid = game.place("psycho-squad", for: 1)
        game.setGigs([(6, 3)], for: 0)
        game.performAttack(1, attackerUid: uid, target: .gigs)
        XCTAssertEqual(game.players[0].legends.filter(\.faceUp).count, 1)
        XCTAssertEqual(game.players[0].eddiesReady, 1)
        XCTAssertEqual(controller.blocksAsked, 1)
        XCTAssertEqual(game.players[1].gigs.count, 1)
    }

    func testHumanCannotCallTwiceInTheSameTurn() {
        let controller = ScriptedController()
        var game = humanGame(side: 0, controller: controller, legends: [["royce-psycho-on-the-edge", "t-bug-amateur-philosopher"], []])
        game.players[0].eddiesReady = 2
        game.turn = 2
        game.players[0].usage.calls.append(CardUsage.Call(cardId: game.players[0].legends[0].cardId, turn: 2))
        let uid = game.place("psycho-squad", for: 1)
        XCTAssertFalse(game.attackReactions(defender: 0, attacker: 1, attackerUid: uid, target: .gigs).contains { $0.category == .call })
    }

    func testHumanCanPlayAQuickWhenAttacked() {
        let controller = ScriptedController()
        controller.reactionScript = [.quick]
        var game = humanGame(side: 0, controller: controller)
        let target = game.place("corpo-security", for: 0)
        game.players[0].field[0].spent = true
        game.give(["floor-it"], to: 0)
        game.players[0].eddiesReady = 5
        let uid = game.place("psycho-squad", for: 1)
        game.performAttack(1, attackerUid: uid, target: .unit(target))
        XCTAssertTrue(game.players[0].trash.contains(Fixtures.id("floor-it")))
        XCTAssertFalse(game.players[0].hand.contains(Fixtures.id("floor-it")))
    }
}

final class HumanQuickAndCallTests: XCTestCase {
    func testHumanCanPlayCyberpsychosisOnAnEquippedUnit() {
        var game = Fixtures.game()
        game.policyStore = PolicyStore(game.policyStore.pair, human: HumanSeat(side: 0, controller: ScriptedController()))
        let uid = game.place("psycho-squad", for: 0, gears: ["mandibular-upgrade"])
        game.place("corpo-security", for: 0)
        game.give(["cyberpsychosis"], to: 0)
        game.players[0].eddiesReady = 5
        let actions = game.humanActions(0).filter { $0.cardId == Fixtures.id("cyberpsychosis") }
        XCTAssertEqual(Set(actions.map(\.category)), [.ability, .sell])
        let quicks = actions.filter { $0.category == .ability }
        XCTAssertEqual(quicks.count, 1)
        guard case .ability(_, true, let target) = quicks[0].intent else { return XCTFail("capacité depuis la main attendue") }
        XCTAssertEqual(target, uid)
        let before = game.power(0, game.unit(0, uid)!, attacking: true)
        XCTAssertTrue(game.perform(quicks[0].move, 0))
        XCTAssertEqual(game.power(0, game.unit(0, uid)!, attacking: true), before + 3)
        XCTAssertFalse(game.players[0].hand.contains(Fixtures.id("cyberpsychosis")))
    }

    func testAIStillOnlyUsesCyberpsychosisToWin() {
        var game = Fixtures.game()
        let uid = game.place("psycho-squad", for: 0, gears: ["mandibular-upgrade"])
        game.give(["cyberpsychosis"], to: 0)
        game.players[0].eddiesReady = 5
        XCTAssertTrue(game.abilityUses(0, timing: .beforeAttack, subject: .attack(owner: 0, uid: uid)).isEmpty)
    }

    func testRandomLegendCallIsNotAlwaysTheLeftmost() {
        var flipped = Set<Int>()
        for seed in 1...20 {
            var game = Fixtures.game(legends: [["royce-psycho-on-the-edge", "t-bug-amateur-philosopher", "dum-dum-maelstrom-triggerman"], []])
            game.rng = SplitMix64(seed: UInt64(seed))
            game.policyStore = PolicyStore(game.policyStore.pair, human: HumanSeat(side: 0, controller: ScriptedController()))
            game.players[0].eddiesReady = 2
            let call = game.humanActions(0).first { $0.category == .call }!
            XCTAssertTrue(game.perform(call.move, 0))
            flipped.formUnion(game.players[0].legends.indices.filter { game.players[0].legends[$0].faceUp })
        }
        XCTAssertEqual(flipped.count, 3)
    }
}
