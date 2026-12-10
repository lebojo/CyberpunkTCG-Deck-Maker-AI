import XCTest
@testable import SimCore

final class ValueNetworkTests: XCTestCase {
    func testFeaturesFillTheWholeEncoding() {
        var game = Fixtures.game(legends: [["dum-dum-maelstrom-triggerman"], []], active: 1, turn: 6)
        game.players[0].hand = [Fixtures.id("swordwise-huscle"), Fixtures.id("mantis-blades")]
        game.players[0].gigs = [Gig(sides: 6, value: 4), Gig(sides: 20, value: 13)]
        game.players[1].trash = [Fixtures.id("corpo-security")]
        let snapshot = game.valueSnapshot(for: 0)
        XCTAssertEqual(snapshot.dense.count, ValueEncoding.denseCount)
        XCTAssertEqual(snapshot.dense[0], 6)
        XCTAssertEqual(snapshot.dense[1], 0)
        XCTAssertEqual(snapshot.dense[ValueEncoding.globalCount], 2)
        XCTAssertEqual(snapshot.dense[ValueEncoding.globalCount + 1], 17)
        XCTAssertEqual(snapshot.dense[ValueEncoding.globalCount + 2], 13)
        let size = Fixtures.catalog.count
        XCTAssertEqual(Array(snapshot.cards.prefix(2)), [Int32(Fixtures.id("swordwise-huscle")), Int32(Fixtures.id("mantis-blades"))])
        XCTAssertTrue(snapshot.cards.contains(Int32(3 * size + Fixtures.id("corpo-security"))))
        XCTAssertEqual(snapshot.cards.filter { $0 >= Int32(4 * size) }.count, game.players[0].deck.count)
    }

    func testRivalHandStaysHidden() {
        var game = Fixtures.game(active: 0, turn: 3)
        game.players[1].hand = [Fixtures.id("swordwise-huscle")]
        let first = game.valueSnapshot(for: 0)
        game.players[1].hand = [Fixtures.id("mantis-blades")]
        let second = game.valueSnapshot(for: 0)
        XCTAssertEqual(first.dense, second.dense)
        XCTAssertEqual(first.cards, second.cards)
    }

    func testInferenceMatchesAHandComputedNetwork() throws {
        let keys = ["swordwise-huscle", "mantis-blades"]
        let inputs = ValueEncoding.denseCount + ValueEncoding.bagCount * keys.count
        var first = [Float](repeating: 0, count: inputs * 2)
        first[0 * 2 + 0] = 0.5
        first[1 * 2 + 1] = -1
        first[(ValueEncoding.denseCount + 1) * 2 + 0] = 2
        let json: [String: Any] = [
            "denseCount": ValueEncoding.denseCount,
            "bagCount": ValueEncoding.bagCount,
            "cardKeys": keys,
            "layers": [
                ["inputs": inputs, "outputs": 2, "weights": first, "bias": [0.25, 1]],
                ["inputs": 2, "outputs": 1, "weights": [1, -0.5], "bias": [0.1]],
            ],
        ]
        let file = try JSONDecoder().decode(ValueNetworkFile.self, from: JSONSerialization.data(withJSONObject: json))
        let network = try ValueNetwork(file, catalogKeys: ["mantis-blades", "other", "swordwise-huscle"])
        var dense = [Float](repeating: 0, count: ValueEncoding.denseCount)
        dense[0] = 3
        dense[1] = 0.5
        let probability = dense.withUnsafeBufferPointer { denseBuffer in
            [Int32(0), Int32(1), Int32(2)].withUnsafeBufferPointer { network.probability(dense: denseBuffer, cards: $0, catalogSize: 3) }
        }
        let hidden0 = max(0, 0.25 + 0.5 * 3 + 2)
        let hidden1 = max(0, 1 - 0.5)
        let logit = 0.1 + hidden0 - 0.5 * hidden1
        XCTAssertEqual(probability, 1 / (1 + exp(-logit)), accuracy: 1e-5)
    }

    func testStandardUsesTheLearnedTurnPlan() {
        XCTAssertEqual(AITweaks.parse("learnedB"), .learnedAlternate)
        XCTAssertEqual(AITweaks.parse("fights,board,learned,leaf"), [.fightShortlist, .heavierBoard, .learnedValue, .leafValue])
        XCTAssertEqual(AITweaks.parse("learned"), .learnedValue)
        XCTAssertEqual(AITweaks.parse("fights,board,learned"), [.fightShortlist, .heavierBoard, .learnedValue])
        XCTAssertEqual(AITweaks.standard, [.fightShortlist, .learnedValue, .leafValue, .turnPlan])
    }

    func testLeafSearchScoresTheBranchWithoutRollouts() {
        var game = Fixtures.game(active: 1, turn: 5)
        game.policies = SidePair(Policy(depth: 5, tweaks: [.learnedValue, .leafValue]), Policy(depth: 5))
        XCTAssertEqual(game.searchValue(game, for: 0, depth: 5), game.evaluate(0), accuracy: 1e-9)
    }

    func testBundledNetworkLoadsAndChangesTheEvaluation() throws {
        guard ProcessInfo.processInfo.environment[ValueNetwork.environmentKey] == nil else { return }
        XCTAssertNotNil(ValueNetwork.shared)
        var game = Fixtures.game(active: 0, turn: 5)
        game.policies = SidePair(Policy(depth: 1, tweaks: [.learnedValue]), Policy(depth: 1))
        let probability = try XCTUnwrap(game.learnedWinProbability(0))
        XCTAssertTrue(probability > 0 && probability < 1)
        XCTAssertEqual(game.evaluate(0), try XCTUnwrap(game.learnedScore(0)), accuracy: 1e-9)
    }
}
