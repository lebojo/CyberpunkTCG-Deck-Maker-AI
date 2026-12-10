struct SitePayment {
    let player: SitePlayer
    var legendCosts: [String: Int] = [:]

    func completing(_ action: SiteAction) -> SiteAction {
        guard let payload = action.payload, let cost = payload["paymentCost"]?.intValue, cost > 0, payload["paymentCardIds"] == nil else { return action }
        let listed = payload["excludedPaymentCardIds"]?.allStrings ?? []
        let excluded = Set([payload["cardId"]?.stringValue, payload["targetId"]?.stringValue].compactMap { $0 } + listed)
        let sources = Array(orderedSources().filter { !excluded.contains($0) }.prefix(cost))
        var completed = action
        completed.payload = payload.setting("paymentCardIds", to: .array(sources.map(SiteJSON.string)))
        return completed
    }

    func orderedSources() -> [String] {
        let eddies = (player.eddies ?? []).filter(\.isReady).map(\.id)
        let legends = (player.legends ?? []).filter(\.isReady).enumerated()
        let ordered = legends.sorted { (spendCost($0.element), $0.offset) < (spendCost($1.element), $1.offset) }
        return eddies + ordered.map(\.element.id)
    }

    func spendCost(_ legend: SiteCard) -> Int {
        legendCosts[legend.id] ?? (legend.faceDown == true ? 0 : 1)
    }
}
