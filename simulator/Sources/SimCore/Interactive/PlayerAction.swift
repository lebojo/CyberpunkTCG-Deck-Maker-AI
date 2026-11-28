public struct PlayerAction: Sendable, Hashable, Identifiable {
    public enum Category: Int, Sendable, Hashable, CaseIterable {
        case play
        case sell
        case call
        case ability
        case goSolo
        case attack
        case endTurn
    }

    public let id: Int
    public let category: Category
    public let title: String
    public let cardId: Int?
    let move: HumanMove

    public var endsTurn: Bool { category == .endTurn }

    public enum Intent: Sendable, Hashable {
        case play(cardId: Int, equip: EquipTarget?)
        case sell(cardId: Int)
        case call(slot: Int)
        case ability(cardId: Int, fromHand: Bool, targetUid: Int?)
        case goSolo(slot: Int)
        case attack(attackerUid: Int, target: AttackTarget)
        case endTurn
    }

    public var intent: Intent {
        switch move {
        case .call(let slot): return .call(slot: slot)
        case .search(let action):
            switch action {
            case .play(let id, let target): return .play(cardId: id, equip: target)
            case .sell(let id): return .sell(cardId: id)
            case .ability(let use): return .ability(cardId: use.cardId, fromHand: use.isFromHand, targetUid: use.option.target.unitUid)
            case .goSolo(let slot): return .goSolo(slot: slot)
            case .attack(let uid, let target): return .attack(attackerUid: uid, target: target)
            default: return .endTurn
            }
        }
    }
}

enum HumanMove: Sendable, Hashable {
    case search(SearchAction)
    case call(slot: Int)
}

public struct IncomingAttack: Sendable, Hashable {
    public let attackerUid: Int
    public let attackerCardId: Int
    public let power: Int
    public let target: AttackTarget
    public let targetCardId: Int?
    public let steals: Int
    public let byRival: Bool
}

public enum ReactionStage: Sendable, Hashable {
    case attackDeclared
    case fight
}

public struct ReactionOption: Sendable, Hashable, Identifiable {
    public enum Category: Sendable, Hashable {
        case pass
        case block
        case call
        case quick
    }

    public let id: Int
    public let category: Category
    public let title: String
    public let cardId: Int?
    public let power: Int?
    let move: ReactionMove

    public var closesWindow: Bool { category == .pass || category == .block }
}

enum ReactionMove: Sendable, Hashable {
    case pass
    case block(uid: Int)
    case call(slot: Int)
    case ability(AbilityUse)
}

extension AbilityUse {
    var isFromHand: Bool {
        if case .hand = source { return true }
        return false
    }
}

extension AbilityTarget {
    var unitUid: Int? {
        if case .unit(_, let uid) = self { return uid }
        return nil
    }
}
