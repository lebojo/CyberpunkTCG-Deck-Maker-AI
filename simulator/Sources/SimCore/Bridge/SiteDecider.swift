struct SiteDecider {
    var game: Game
    let state: SiteState
    let index: SiteIndex
    let resolver: SiteCardResolver
    let memo: SiteJSON?
    var quickReactions = false

    let me = SiteGameBuilder.me
    let rival = SiteGameBuilder.rival

    var mapper: SiteActionMapper { SiteActionMapper(state: state, index: index, resolver: resolver, game: game) }
    var primary: [SiteAction] { state.controls?.primaryActions ?? [] }

    mutating func decide() -> SiteResponse {
        if let winner = state.game?.winnerId { return SiteResponse(action: nil, reason: "Partie terminée (gagnant : \(winner)).") }
        if let pending = state.controls?.pending, pending.actorId == state.seat.playerId, let actions = pending.actions, !actions.isEmpty {
            return answer(pending, actions: actions)
        }
        if state.controls?.canChooseTurnOrder == true {
            return SiteResponse(action: SiteAction(type: "choose_turn_order", payload: .object(["choice": .string("first")])), reason: "Je commence.")
        }
        if state.controls?.canKeepOpeningHand == true { return openingHand() }
        if state.isOurTurn, let roll = gigRoll() { return roll }
        if state.isOurTurn, ["play", "attack"].contains(state.game?.turnStep ?? ""), primary.first(.endTurn) != nil { return mainStep() }
        if mainStepWithoutEndTurn { return mainStep() }
        return SiteResponse(action: nil, reason: "Rien à décider pour l'instant.")
    }

    var mainStepWithoutEndTurn: Bool {
        guard state.isOurTurn, state.controls?.pending == nil, state.game?.turnStep != "ready_roll" else { return false }
        return !state.requiredAttackerIds.isEmpty || !state.legalActions.isEmpty
    }

    func forcedAttack() -> SiteResponse? {
        let required = state.requiredAttackerIds
        let declares = (mapper.me.field ?? []).flatMap { card in card.legalActions.all(.declareAttack).map { (card: card, action: $0) } }
        guard let pick = declares.first(where: { required.contains($0.card.id) || !required.isDisjoint(with: $0.action.referencedIds) }) ?? declares.first else { return nil }
        return SiteResponse(action: pick.action, reason: "Attaque obligatoire avec \(pick.card.name ?? "?").", memo: .object(["attacker": .string(pick.card.id)]))
    }

    mutating func openingHand() -> SiteResponse {
        let keep = SiteAction(type: "keep_starting_hand", payload: .object([:]))
        guard game.shouldMulligan(me) else { return SiteResponse(action: keep, reason: "Je garde ma main.") }
        if let mulligan = (primary + state.legalActions).first(.mulligan) {
            return SiteResponse(action: mulligan, reason: "Mulligan : main jugée faible.")
        }
        if state.controls?.canMulligan == true {
            return SiteResponse(action: SiteAction(type: "mulligan_starting_hand", payload: .object([:])), reason: "Mulligan : main jugée faible.")
        }
        return SiteResponse(action: keep, reason: "Main jugée faible, mais le mulligan n'est pas possible : je garde.")
    }

    mutating func gigRoll() -> SiteResponse? {
        let dice = (state.me?.dicePool ?? []).filter { $0.canRoll == true }
        guard !dice.isEmpty else { return nil }
        let options = Array(Set(dice.map(\.sides))).sorted()
        let sides = game.chooseGigDie(me, options: options)
        guard let die = dice.first(where: { $0.sides == sides }) ?? dice.first else { return nil }
        return SiteResponse(action: SiteAction(type: "roll_die", payload: .object(["dieId": .string(die.id)])), reason: "Je lance le d\(die.sides).")
    }

    mutating func mainStep() -> SiteResponse {
        let mapper = self.mapper
        let step = game.siteMainStep(me) { mapper.map($0) != nil }
        let label = describe(step)
        if let choice = mapper.map(step.action) {
            return SiteResponse(action: choice.action, reason: label, memo: choice.memo)
        }
        if let fallback = primary.first(.endTurn) {
            return SiteResponse(action: fallback, reason: label + " — action introuvable sur le site, je finis le tour.")
        }
        if var forced = forcedAttack() {
            forced.reason = label + " — fin de tour indisponible. " + forced.reason
            return forced
        }
        return SiteResponse(action: nil, reason: label + " — ni action correspondante ni fin de tour sur le site.")
    }

    func describe(_ step: SiteStep) -> String {
        let prefix: String
        switch step.plan {
        case .bluff: prefix = "Bluff : je garde du mana ouvert. "
        case .guardHome: prefix = "Je garde mes Blockers. "
        default: prefix = ""
        }
        switch step.action {
        case .endTurn, .guardHome, .bluff, .greedyTurn: return prefix + "Je finis le tour."
        case .sell(let id): return prefix + "Je vends \(game.name(id))."
        case .call: return prefix + "J'appelle une Légende."
        case .play(let id, _): return prefix + "Je joue \(game.name(id))."
        case .goSolo(let slot): return prefix + "Go Solo avec \(game.name(game.players[me].legends[slot].cardId))."
        case .attack(let uid, let target):
            let attacker = game.unit(me, uid).map { game.name($0.cardId) } ?? "?"
            switch target {
            case .gigs: return prefix + "J'attaque les Gigs avec \(attacker)."
            case .unit(let targetUid): return prefix + "J'attaque \(game.unit(rival, targetUid).map { game.name($0.cardId) } ?? "?") avec \(attacker)."
            }
        case .ability(let use): return prefix + "J'utilise \(game.name(use.cardId))."
        }
    }
}
