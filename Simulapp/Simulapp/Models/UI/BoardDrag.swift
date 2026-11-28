import CoreGraphics
import SimCore

enum BoardDrag: Hashable {
    case hand(cardId: Int)
    case unit(uid: Int)
    case legend(slot: Int)
}

struct DraggedCard: Equatable {
    let drag: BoardDrag
    let cardId: Int
    let width: CGFloat
}

enum DropHighlight {
    case none
    case available
    case targeted

    var isTargeted: Bool { self == .targeted }
    var isActive: Bool { self != .none }
}

enum DropZone: Hashable {
    case myField
    case myUnit(uid: Int)
    case myLegend(slot: Int)
    case sell
    case rivalGigs
    case rivalUnit(uid: Int)

    var isHostile: Bool {
        switch self {
        case .rivalGigs, .rivalUnit: true
        default: false
        }
    }

    func intents(for drag: BoardDrag) -> [PlayerAction.Intent] {
        switch (drag, self) {
        case (.hand(let id), .myField): [.play(cardId: id, equip: nil), .ability(cardId: id, fromHand: true, targetUid: nil)]
        case (.hand(let id), .myUnit(let uid)): [.play(cardId: id, equip: .unit(uid)), .ability(cardId: id, fromHand: true, targetUid: uid), .play(cardId: id, equip: nil)]
        case (.hand(let id), .rivalUnit(let uid)): [.ability(cardId: id, fromHand: true, targetUid: uid)]
        case (.hand(let id), .myLegend(let slot)): [.play(cardId: id, equip: .legend(slot))]
        case (.hand(let id), .sell): [.sell(cardId: id)]
        case (.unit(let uid), .rivalGigs): [.attack(attackerUid: uid, target: .gigs)]
        case (.unit(let uid), .rivalUnit(let target)): [.attack(attackerUid: uid, target: .unit(target))]
        case (.legend(let slot), .myField): [.goSolo(slot: slot)]
        default: []
        }
    }
}
