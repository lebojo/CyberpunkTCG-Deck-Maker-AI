public struct SiteAction: Sendable, Hashable, Codable {
    public var type: String
    public var payload: SiteJSON?
    public var label: String?

    public init(type: String, payload: SiteJSON? = nil, label: String? = nil) {
        self.type = type
        self.payload = payload
        self.label = label
    }

    var referencedIds: [String] { payload?.allStrings ?? [] }
}

public struct SiteCard: Sendable, Codable {
    public var id: String
    public var cardId: String?
    public var name: String?
    public var type: String?
    public var faceDown: Bool?
    public var exhausted: Bool?
    public var power: Int?
    public var canDeclareAttackThisTurn: Bool?
    public var slotIndex: Int?
    public var attachments: [SiteCard]?
    public var actions: [SiteAction]?

    var isReady: Bool { exhausted != true }
    var isHidden: Bool { faceDown == true && cardId == nil }
    var legalActions: [SiteAction] { (actions ?? []) + (attachments ?? []).flatMap(\.legalActions) }
}

public struct SiteDie: Sendable, Codable {
    public var id: String
    public var sides: Int
    public var value: Int?
    public var available: Bool?
    public var canRoll: Bool?
}

public struct SitePlayer: Sendable, Codable {
    public var id: String
    public var handCount: Int?
    public var deckCount: Int?
    public var hasMulliganed: Bool?
    public var soldCardThisTurn: Bool?
    public var calledLegendThisTurn: Bool?
    public var hand: [SiteCard]?
    public var field: [SiteCard]?
    public var trash: [SiteCard]?
    public var eddies: [SiteCard]?
    public var legends: [SiteCard]?
    public var dicePool: [SiteDie]?
    public var gigDice: [SiteDie]?

    var allCards: [SiteCard] {
        let zones = [hand, field, trash, eddies, legends].compactMap { $0 }.flatMap { $0 }
        return zones + zones.flatMap { $0.attachments ?? [] }
    }
}

public struct SiteGameInfo: Sendable, Codable {
    public var stage: String?
    public var turnStep: String?
    public var activePlayerId: String?
    public var turnNumber: Int?
    public var overtime: Bool?
    public var winnerId: String?
}

public struct SitePending: Sendable, Codable {
    public var type: String?
    public var actorId: String?
    public var prompt: String?
    public var actions: [SiteAction]?
    public var sourceCard: SiteCard?
}

public struct SiteControls: Sendable, Codable {
    public var canChooseTurnOrder: Bool?
    public var canKeepOpeningHand: Bool?
    public var canMulligan: Bool?
    public var primaryActions: [SiteAction]?
    public var pending: SitePending?
    public var requiredAttacker: SiteJSON?
}

public struct SiteSelf: Sendable, Codable {
    public var playerId: String
}

public struct SiteState: Sendable, Codable {
    public var game: SiteGameInfo?
    public var players: [String: SitePlayer]
    public var controls: SiteControls?
    public var seat: SiteSelf

    enum CodingKeys: String, CodingKey {
        case game
        case players
        case controls
        case seat = "self"
    }

    var me: SitePlayer? { players[seat.playerId] }
    var rival: SitePlayer? { players.first { $0.key != seat.playerId }?.value }
    var isOurTurn: Bool { game?.activePlayerId == seat.playerId }
    var requiredAttackerIds: Set<String> { Set(controls?.requiredAttacker?.allStrings ?? []) }

    var legalActions: [SiteAction] {
        var actions = controls?.primaryActions ?? []
        if let me {
            for card in (me.hand ?? []) + (me.field ?? []) + (me.legends ?? []) + (me.eddies ?? []) { actions += card.legalActions }
        }
        return actions
    }
}

public struct SiteRequest: Sendable, Codable {
    public var state: SiteState
    public var deck: String
    public var opponentDeck: String?
    public var decksDirectory: String?
    public var depth: Int?
    public var tweaks: String?
    public var seed: UInt64?
    public var memo: SiteJSON?
    public var quickReactions: Bool?
}

public struct SiteResponse: Sendable, Codable {
    public var action: SiteAction?
    public var reason: String
    public var memo: SiteJSON?
    public var value: Double?

    public init(action: SiteAction?, reason: String, memo: SiteJSON? = nil) {
        self.action = action
        self.reason = reason
        self.memo = memo
    }
}
