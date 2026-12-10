import XCTest
@testable import SimCore
@testable import SimRunner

final class AITweaksTests: XCTestCase {
    func testBothSeatsShareTheStandardAIByDefault() throws {
        let options = try OptionParser.parse(["a.txt", "b.txt", "--depth", "5"])
        XCTAssertTrue(options.isSymmetric)
        XCTAssertEqual(options.policy, options.policyB)
        XCTAssertEqual(options.policy.tweaks, .standard)
        XCTAssertEqual(Policy(depth: 5), options.policy)
    }

    func testReferenceSeatKeepsTheSameDepth() throws {
        let options = try OptionParser.parse(["a.txt", "b.txt", "--depth", "4", "--reference-b"])
        XCTAssertFalse(options.isSymmetric)
        XCTAssertEqual(options.policyB.tweaks, AITweaks.none)
        XCTAssertEqual(options.policy.depth, options.policyB.depth)
    }

    func testTweakListsAreParsed() throws {
        let options = try OptionParser.parse(["a.txt", "b.txt", "c.txt", "--gauntlet", "--tweaks-a", "fights", "--tweaks-b", "none"])
        XCTAssertEqual(options.tweaksA, .fightShortlist)
        XCTAssertEqual(options.tweaksB, AITweaks.none)
        XCTAssertThrowsError(try OptionParser.parse(["a.txt", "b.txt", "--tweaks-a", "unknown"]))
        XCTAssertThrowsError(try OptionParser.parse(["a.txt", "b.txt", "c.txt", "--reference-b"]))
        XCTAssertThrowsError(try OptionParser.parse(["a.txt", "b.txt", "--tournaments", "2", "--reference-b"]))
    }

    func testSimulatedWorldsKeepEachSeatTweaks() {
        var game = Fixtures.game(active: 0, turn: 3)
        game.policies = SidePair(Policy(depth: 2), Policy(depth: 2, tweaks: AITweaks.none))
        let world = game.determinizedWorld(for: 0)
        XCTAssertEqual(world.policies[0].config.tweaks, .standard)
        XCTAssertEqual(world.policies[1].config.tweaks, .standard)
        let rivalWorld = game.determinizedWorld(for: 1)
        XCTAssertEqual(rivalWorld.policies[1].config.tweaks, AITweaks.none)
        XCTAssertEqual(rivalWorld.policies[0].config.tweaks, AITweaks.none)
    }

    func testAsymmetricDuelIsReproducible() {
        let catalog = Fixtures.catalog
        let deck = DeckList(name: "A", legends: ["dum-dum-maelstrom-triggerman", "river-ward-detective-on-the-hunt", "royce-psycho-on-the-edge"].map { Fixtures.id($0) },
                            main: Array(repeating: Fixtures.id("swordwise-huscle"), count: 20) + Array(repeating: Fixtures.id("mantis-blades"), count: 20))
        let first = Simulator.playOne(catalog: catalog, decks: [deck, deck], index: 1, seed: 3, policy: Policy(depth: 1), policyB: Policy(depth: 1, tweaks: AITweaks.none)).summary
        let second = Simulator.playOne(catalog: catalog.isolatedCopy(), decks: [deck, deck], index: 1, seed: 3, policy: Policy(depth: 1), policyB: Policy(depth: 1, tweaks: AITweaks.none)).summary
        XCTAssertEqual(first.winner, second.winner)
        XCTAssertEqual(first.turns, second.turns)
    }
}
