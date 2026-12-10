enum SiteVerb: CaseIterable, Sendable {
    case endTurn
    case sell
    case play
    case call
    case goSolo
    case ability
    case declareAttack
    case chooseAttackTarget
    case cancelAttack
    case rollDie
    case keepHand
    case mulligan
    case turnOrder
    case passDefense
    case block
    case quick
    case stealGig

    var types: [String] {
        switch self {
        case .endTurn: return ["end_turn"]
        case .sell: return ["sell_card"]
        case .play: return ["play_card"]
        case .call: return ["call_legend"]
        case .goSolo: return ["go_solo"]
        case .ability: return ["activate_ability", "use_ability"]
        case .declareAttack: return ["declare_attack"]
        case .chooseAttackTarget: return ["choose_attack_target"]
        case .cancelAttack: return ["cancel_attack_declaration"]
        case .rollDie: return ["roll_die"]
        case .keepHand: return ["keep_starting_hand"]
        case .mulligan: return ["mulligan", "mulligan_starting_hand"]
        case .turnOrder: return ["choose_turn_order"]
        case .passDefense: return ["pass_defense"]
        case .block: return ["declare_block", "block"]
        case .quick: return ["play_quick", "use_quick"]
        case .stealGig: return ["choose_steal_gig"]
        }
    }

    var hints: [String] {
        switch self {
        case .goSolo: return ["solo"]
        case .ability: return ["abilit", "activate_"]
        case .mulligan: return ["mulligan"]
        case .block: return ["block"]
        case .quick: return ["quick"]
        case .call: return ["call"]
        default: return []
        }
    }

    func matches(_ action: SiteAction) -> Bool {
        if types.contains(action.type) { return true }
        let known = SiteVerb.allCases.flatMap(\.types)
        guard !known.contains(action.type) else { return false }
        return hints.contains { action.type.contains($0) }
    }
}

extension Array where Element == SiteAction {
    func first(_ verb: SiteVerb) -> SiteAction? {
        first { verb.matches($0) }
    }

    func all(_ verb: SiteVerb) -> [SiteAction] {
        filter { verb.matches($0) }
    }
}
