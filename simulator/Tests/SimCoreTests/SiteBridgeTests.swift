import XCTest
@testable import SimCore

final class SiteBridgeTests: XCTestCase {
    static let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    static let deckPath = folder.appendingPathComponent("../../Decks/YYR/Maelstrom_Gear_Final.txt").standardized.path

    func exampleState() throws -> SiteState {
        let data = try Data(contentsOf: Self.folder.appendingPathComponent("Resources/site-main-phase.json"))
        return try JSONDecoder().decode(SiteState.self, from: data)
    }

    func request(_ state: SiteState, memo: SiteJSON? = nil) -> SiteRequest {
        SiteRequest(state: state, deck: Self.deckPath, opponentDeck: nil, decksDirectory: nil, depth: 1, seed: 7, memo: memo)
    }

    func withoutPayment(_ action: SiteAction) -> SiteAction {
        guard case .object(var fields) = action.payload else { return action }
        fields["paymentCardIds"] = nil
        return SiteAction(type: action.type, payload: .object(fields))
    }

    func testDecodesTheMainPhaseSnapshot() throws {
        let state = try exampleState()
        XCTAssertEqual(state.seat.playerId, "player1")
        XCTAssertTrue(state.isOurTurn)
        XCTAssertEqual(state.me?.hand?.count, 3)
        let types = Set(state.legalActions.map(\.type))
        XCTAssertEqual(types, ["end_turn", "sell_card", "play_card", "call_legend"])
    }

    func testRebuildsOurSideOfTheBoard() throws {
        let state = try exampleState()
        let catalog = Fixtures.catalog
        let deck = try DeckList.load(path: Self.deckPath, catalog: catalog)
        let build = SiteGameBuilder(catalog: catalog).build(state: state, ourDeck: deck, rivalDeck: deck, policy: Policy(depth: 1), seed: 3)
        let me = build.game.players[SiteGameBuilder.me]
        XCTAssertEqual(me.hand.count, 3)
        XCTAssertEqual(me.gigs, [Gig(sides: 12, value: 10)])
        XCTAssertEqual(me.fixer, [4, 6, 8, 10, 20])
        XCTAssertEqual(me.legends.filter(\.spent).count, 2)
        XCTAssertEqual(build.game.availableMana(SiteGameBuilder.me), 1)
        XCTAssertEqual(build.game.players[SiteGameBuilder.rival].hand.count, 6)
        XCTAssertEqual(build.game.active, SiteGameBuilder.me)
    }

    func testMainPhaseDecisionIsALegalSiteAction() throws {
        let state = try exampleState()
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        let action = try XCTUnwrap(response.action)
        XCTAssertTrue(state.legalActions.contains(withoutPayment(action)) || state.legalActions.map(withoutPayment).contains(withoutPayment(action)), "\(action)")
        XCTAssertFalse(response.reason.isEmpty)
    }

    func testPaymentUsesTheReadyLegend() throws {
        let state = try exampleState()
        let detonate = try XCTUnwrap(state.me?.hand?.first { $0.cardId == "detonate" }?.actions?.first { $0.type == "play_card" })
        let paid = SitePayment(player: try XCTUnwrap(state.me)).completing(detonate)
        XCTAssertEqual(paid.payload?["paymentCardIds"], .array([.string("a8e765b9-d704-4934-bc94-e95639b94387")]))
        XCTAssertEqual(paid.payload?["cardId"], detonate.payload?["cardId"])
    }

    func testPaymentSkipsTheCardsTheSiteExcludes() throws {
        let state = try exampleState()
        let me = try XCTUnwrap(state.me)
        let payer = SitePayment(player: me)
        let first = try XCTUnwrap(payer.orderedSources().first)
        let ability = SiteAction(type: "activate_johnny_rocking_renegade", payload: .object([
            "cardId": .string("johnny"),
            "excludedPaymentCardIds": .array([.string(first)]),
            "paymentCost": .integer(1),
        ]))
        let paid = payer.completing(ability)
        XCTAssertFalse(paid.payload?["paymentCardIds"]?.allStrings.contains(first) ?? true)
    }

    func testPaymentSpendsFaceDownLegendsBeforeFaceUpOnes() throws {
        let json = #"{"id": "p", "eddies": [{"id": "eddie"}], "legends": [{"id": "johnny", "cardId": "johnny_silverhand_rocking_renegade", "faceDown": false}, {"id": "kerry", "faceDown": false}, {"id": "hidden", "faceDown": true}]}"#
        let player = try JSONDecoder().decode(SitePlayer.self, from: Data(json.utf8))
        XCTAssertEqual(SitePayment(player: player).orderedSources(), ["eddie", "hidden", "johnny", "kerry"])
        XCTAssertEqual(SitePayment(player: player, legendCosts: ["johnny": 6, "kerry": 2, "hidden": 0]).orderedSources(), ["eddie", "hidden", "kerry", "johnny"])
    }

    func testCardSpecificActivationsCountAsAbilities() {
        XCTAssertTrue(SiteVerb.ability.matches(SiteAction(type: "activate_johnny_rocking_renegade", payload: .object([:]))))
        XCTAssertFalse(SiteVerb.ability.matches(SiteAction(type: "resolve_fixer_die_roll_replacement", payload: .object([:]))))
    }

    func testKeepsTheOpeningHandWhenAsked() throws {
        var state = try exampleState()
        state.controls?.canKeepOpeningHand = true
        state.controls?.primaryActions = []
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action?.type, "keep_starting_hand")
    }

    func testRollsADieTheSiteAllows() throws {
        var state = try exampleState()
        state.players["player1"]?.dicePool = [
            SiteDie(id: "die-6", sides: 6, value: nil, available: true, canRoll: true),
            SiteDie(id: "die-20", sides: 20, value: nil, available: true, canRoll: false),
        ]
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, SiteAction(type: "roll_die", payload: .object(["dieId": .string("die-6")])))
    }

    func testStealsTheGigMatchingOurOwnValue() throws {
        var state = try exampleState()
        state.players["player2"]?.gigDice = [
            SiteDie(id: "gig-a", sides: 6, value: 3, available: nil, canRoll: nil),
            SiteDie(id: "gig-b", sides: 12, value: 10, available: nil, canRoll: nil),
        ]
        let options = ["gig-a", "gig-b"].map { SiteAction(type: "choose_steal_gig", payload: .object(["gigId": .string($0)])) }
        state.controls?.pending = SitePending(type: "choose_steal_gig", actorId: "player1", prompt: nil, actions: options, sourceCard: nil)
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, options[1])
    }

    func testAttackTargetFollowsTheMemo() throws {
        var state = try exampleState()
        let gigs = SiteAction(type: "choose_attack_target", payload: .object(["targetType": .string("player")]))
        let unit = SiteAction(type: "choose_attack_target", payload: .object(["targetType": .string("unit"), "targetId": .string("rival-unit")]))
        state.controls?.pending = SitePending(type: "attack_target", actorId: "player1", prompt: nil, actions: [unit, gigs], sourceCard: nil)
        let memo = SiteJSON.object(["attacker": .string("x"), "target": .string("player")])
        let response = try SiteBridge.decide(request(state, memo: memo), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, gigs)
    }

    func testDefensePassesWithoutManaOrBlocker() throws {
        var state = try exampleState()
        state.game?.activePlayerId = "player2"
        let spent = state.players["player1"]?.legends?.map { card -> SiteCard in
            var copy = card
            copy.exhausted = true
            return copy
        }
        state.players["player1"]?.legends = spent
        let pass = SiteAction(type: "pass_defense", payload: .object([:]))
        state.controls?.pending = SitePending(type: "defense", actorId: "player1", prompt: "Gig attack", actions: [pass], sourceCard: nil)
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, pass)
    }

    func testWaitsDuringTheRivalTurn() throws {
        var state = try exampleState()
        state.game?.activePlayerId = "player2"
        state.controls?.primaryActions = []
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertNil(response.action)
    }

    func card(_ id: String, key: String, name: String, exhausted: Bool = false, attachments: [SiteCard]? = nil, actions: [SiteAction]? = nil) -> SiteCard {
        SiteCard(id: id, cardId: key, name: name, faceDown: false, exhausted: exhausted, attachments: attachments, actions: actions)
    }

    func makeDecider(_ state: SiteState, memo: SiteJSON? = nil, quickReactions: Bool = false) throws -> SiteDecider {
        let catalog = Fixtures.catalog
        let deck = try DeckList.load(path: Self.deckPath, catalog: catalog)
        let build = SiteGameBuilder(catalog: catalog).build(state: state, ourDeck: deck, rivalDeck: deck, policy: Policy(depth: 1), seed: 5)
        return SiteDecider(game: build.game, state: state, index: build.index, resolver: SiteCardResolver(catalog: catalog), memo: memo, quickReactions: quickReactions)
    }

    func forcedAttackState(keepOtherActions: Bool) throws -> SiteState {
        var state = try exampleState()
        let declare = SiteAction(type: "declare_attack", payload: .object(["cardId": .string("goons")]), label: "DECLARE ATTACK")
        state.players["player1"]?.field = [card("goons", key: "maelstrom_goons", name: "Maelstrom Goons", actions: [declare])]
        state.controls?.primaryActions = []
        state.controls?.requiredAttacker = .object(["cardId": .string("goons")])
        if !keepOtherActions {
            let hand = state.players["player1"]?.hand?.map { card -> SiteCard in var copy = card; copy.actions = []; return copy }
            let legends = state.players["player1"]?.legends?.map { card -> SiteCard in var copy = card; copy.actions = []; return copy }
            state.players["player1"]?.hand = hand
            state.players["player1"]?.legends = legends
        }
        return state
    }

    func testForcedAttackWithoutEndTurnDeclaresTheRequiredAttacker() throws {
        let state = try forcedAttackState(keepOtherActions: false)
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action?.type, "declare_attack")
        XCTAssertEqual(response.action?.payload?["cardId"], .string("goons"))
        XCTAssertEqual(response.memo?["attacker"], .string("goons"))
    }

    func testForcedAttackTurnStillAnswersWithALegalAction() throws {
        let state = try forcedAttackState(keepOtherActions: true)
        for seed in [1, 2, 3] as [UInt64] {
            var request = request(state)
            request.seed = seed
            let response = try SiteBridge.decide(request, catalog: Fixtures.catalog)
            let action = try XCTUnwrap(response.action, response.reason)
            XCTAssertTrue(state.legalActions.map(withoutPayment).contains(withoutPayment(action)), "\(action)")
        }
    }

    func testRequiredAttackerMustAttackInTheSimulation() throws {
        let state = try forcedAttackState(keepOtherActions: false)
        let decider = try makeDecider(state)
        let uid = try XCTUnwrap(decider.index.unitUid["goons"])
        XCTAssertEqual(decider.game.unit(SiteGameBuilder.me, uid)?.mustAttackOnTurn, decider.game.turn)
    }

    func testWithoutRequiredAttackerOrActionsNothingIsSent() throws {
        var state = try forcedAttackState(keepOtherActions: false)
        state.controls?.requiredAttacker = nil
        state.players["player1"]?.field = []
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertNil(response.action)
    }

    func defenseState(prompt: String, ourField: [SiteCard] = [], hand: [SiteCard]? = nil, actions: [SiteAction]) -> SiteState {
        var state = try! exampleState()
        state.game?.activePlayerId = "player2"
        state.game?.turnStep = "attack"
        state.controls?.primaryActions = []
        let attacker = card("squad", key: "maxtac_squadron", name: "MaxTac Squadron", exhausted: true)
        state.players["player2"]?.field = [attacker]
        state.players["player1"]?.field = ourField
        state.players["player1"]?.eddies = [card("eddie-1", key: "detonate", name: "Detonate"), card("eddie-2", key: "detonate", name: "Detonate")]
        if let hand { state.players["player1"]?.hand = hand }
        let legends = state.players["player1"]?.legends?.map { card -> SiteCard in var copy = card; copy.actions = []; return copy }
        state.players["player1"]?.legends = legends
        state.controls?.pending = SitePending(type: "defense", actorId: "player1", prompt: prompt, actions: actions, sourceCard: attacker)
        return state
    }

    func testDefenseReadsTheAttackedUnitFromThePrompt() throws {
        let pass = SiteAction(type: "pass_defense", payload: .object([:]), label: "PASS")
        let state = defenseState(prompt: "Bojo: MaxTac Squadron is making a unit attack on Maelstrom Goons. Pass, call a face-down Legend, or use a QUICK card or ability.",
                                 ourField: [card("goons", key: "maelstrom_goons", name: "Maelstrom Goons")], actions: [pass])
        let decider = try makeDecider(state)
        let uid = try XCTUnwrap(decider.index.unitUid["goons"])
        XCTAssertEqual(decider.attackedTarget(in: state.controls?.pending?.prompt), .unit(uid))
        XCTAssertEqual(decider.attackedTarget(in: "Bojo: MaxTac Squadron is making a Gig attack on Bojo's Gigs. Pass, or call a face-down Legend."), .gigs)
    }

    var takeControlHand: [SiteCard] { [card("take-control", key: "take_control", name: "Take Control")] }
    let quickWindow = SiteAction(type: "site_quick_window", payload: .object([:]), label: "USE QUICK")
    let passDefense = SiteAction(type: "pass_defense", payload: .object([:]), label: "PASS")
    let gigPrompt = "Bojo: MaxTac Squadron is making a Gig attack on Bojo's Gigs. Pass, call a face-down Legend, or use a QUICK card or ability."

    func testUsefulQuickIsOnlyReportedByDefault() throws {
        let state = defenseState(prompt: gigPrompt, hand: takeControlHand, actions: [passDefense, quickWindow])
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, passDefense)
        XCTAssertTrue(response.reason.contains("Quick jugé utile : Take Control"), response.reason)
    }

    func testUsefulQuickTakesTheWindowWhenEnabled() throws {
        let state = defenseState(prompt: gigPrompt, hand: takeControlHand, actions: [passDefense, quickWindow])
        var request = request(state)
        request.quickReactions = true
        let response = try SiteBridge.decide(request, catalog: Fixtures.catalog)
        XCTAssertEqual(response.action?.label, "USE QUICK")
        XCTAssertEqual(response.memo?["quick"], .string("take-control"))
        XCTAssertEqual(response.memo?["quickAttacker"], .string("squad"))
    }

    func testNoQuickWindowMeansNoQuickNote() throws {
        let state = defenseState(prompt: gigPrompt, hand: takeControlHand, actions: [passDefense])
        let response = try SiteBridge.decide(request(state), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, passDefense)
        XCTAssertFalse(response.reason.contains("Quick"), response.reason)
    }

    func testQuickFollowUpPicksThePlannedCard() throws {
        var state = defenseState(prompt: gigPrompt, hand: takeControlHand, actions: [passDefense])
        let other = SiteAction(type: "unknown_choice", payload: .object(["cardId": .string("other")]), label: "PLAY Other")
        let planned = SiteAction(type: "unknown_choice", payload: .object(["cardId": .string("take-control")]), label: "PLAY Take Control")
        state.controls?.pending = SitePending(type: "quick_reaction", actorId: "player1", prompt: nil, actions: [other, planned], sourceCard: nil)
        let memo = SiteJSON.object(["quick": .string("take-control"), "quickCard": .string("Take Control"), "turn": .integer(state.game?.turnNumber ?? 0)])
        let response = try SiteBridge.decide(request(state, memo: memo), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, planned)
        let stale = SiteJSON.object(["quick": .string("take-control"), "turn": .integer((state.game?.turnNumber ?? 0) + 5)])
        XCTAssertFalse(try SiteBridge.decide(request(state, memo: stale), catalog: Fixtures.catalog).reason.hasPrefix("Quick"))
    }

    func testDetonatePrefersTheAttackersGear() throws {
        var state = defenseState(prompt: gigPrompt, actions: [passDefense])
        let blades = card("blades-on-squad", key: "mantis_blades", name: "Mantis Blades")
        let faceplate = card("faceplate-elsewhere", key: "zetatech_faceplate", name: "Zetatech Faceplate")
        state.players["player2"]?.field = [
            card("squad", key: "maxtac_squadron", name: "MaxTac Squadron", exhausted: true, attachments: [blades]),
            card("recruits", key: "6th_street_recruits", name: "6th Street Recruits", attachments: [faceplate]),
        ]
        let options = ["faceplate-elsewhere", "blades-on-squad"].map { SiteAction(type: "resolve_detonate_gear", payload: .object(["cardId": .string($0)])) }
        state.controls?.pending = SitePending(type: "detonate_gear_choice", actorId: "player1", prompt: nil, actions: options, sourceCard: nil)
        let response = try SiteBridge.decide(request(state, memo: .object(["quickAttacker": .string("squad")])), catalog: Fixtures.catalog)
        XCTAssertEqual(response.action, options[1])
    }
}
