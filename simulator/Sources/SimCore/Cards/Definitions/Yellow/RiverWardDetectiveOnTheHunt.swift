struct RiverWardDetectiveOnTheHunt: GameCard {
    let data: CardData
    let listens: EventMask = .defeated
    var hints: AIHints { .with { $0.manaReluctance = 6 } }

    static let freeGear = 0
    static let freeGearInFight = 1
    static let maximumCost = 2

    var abilities: [ActivatedAbility] {
        [
            ActivatedAbility(index: Self.freeGear, name: "River Ward : Gear gratuit", timing: .mainAction),
            ActivatedAbility(index: Self.freeGearInFight, name: "River Ward : Gear gratuit en combat", timing: .fight),
        ]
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
        if ability.index == Self.freeGearInFight {
            guard query.fightOwnUnit != nil else { return [] }
            let distinct = gears.enumerated().filter { gears.firstIndex(of: $0.element) == $0.offset }.map(\.element)
            return distinct.map { AbilityOption(ability: Self.freeGearInFight, target: .card($0), fight: .power(own: query.stats($0).power, other: 0)) }
        }
        return gears.compactMap { id in
            guard let value = query.playValue(id) else { return nil }
            return AbilityOption(ability: Self.freeGear, target: .card(id), value: value + 40)
        }
    }

    func activate(_ option: AbilityOption, in context: inout EffectContext) -> Bool {
        guard case .card(let id) = option.target, let slot = context.selfLegendSlot, !context.legends()[slot].spent else { return false }
        let host = option.ability == Self.freeGearInFight ? context.fightOwnUnit.map { EquipTarget.unit($0.uid) } : nil
        if option.ability == Self.freeGearInFight && host == nil { return false }
        guard context.playFromHand(id, free: true, equipTo: host) else { return false }
        context.spendLegend(slot: slot)
        return true
    }
}
