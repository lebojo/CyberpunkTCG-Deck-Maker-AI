struct RiverWardDetectiveOnTheHunt: GameCard {
    let data: CardData
    let listens: EventMask = .defeated
    var hints: AIHints { .with { $0.manaReluctance = 6 } }

    static let maximumCost = 2

    var abilities: [ActivatedAbility] {
        [ActivatedAbility(index: 0, name: "River Ward : Gear gratuit", speed: .quick)]
    }

    func action(_ event: GameEvent, in context: inout EffectContext) {
        guard case .defeated(let report) = event, report.wasEquipped else { return }
        let looked = context.takeTop(2)
        guard let worst = looked.min(by: { context.stats($0).costValue < context.stats($1).costValue }) else { return }
        var kept = looked
        if let index = kept.firstIndex(of: worst) { kept.remove(at: index) }
        context.putInTrash([worst])
        context.putOnTop(kept)
    }

    func abilityOptions(_ ability: ActivatedAbility, in query: EffectQuery) -> [AbilityOption] {
        let gears = query.hand().filter { query.stats($0).kind == .gear && query.stats($0).costValue <= Self.maximumCost }
        switch query.subject {
        case .fight:
            guard query.fightOwnUnit != nil else { return [] }
            let distinct = gears.enumerated().filter { gears.firstIndex(of: $0.element) == $0.offset }.map(\.element)
            return distinct.map { AbilityOption(ability: 0, target: .card($0), fight: .power(own: query.stats($0).power, other: 0)) }
        case .none:
            return gears.compactMap { id in
                guard let value = query.playValue(id) else { return nil }
                return AbilityOption(ability: 0, target: .card(id), value: value + 40)
            }
        default:
            return []
        }
    }

    func activate(_ option: AbilityOption, in context: inout EffectContext) -> Bool {
        guard case .card(let id) = option.target, let slot = context.selfLegendSlot, !context.legends()[slot].spent else { return false }
        let inFight = option.fight != nil
        let host = inFight ? context.fightOwnUnit.map { EquipTarget.unit($0.uid) } : nil
        if inFight && host == nil { return false }
        guard context.playFromHand(id, free: true, equipTo: host) else { return false }
        context.spendLegend(slot: slot)
        return true
    }
}
