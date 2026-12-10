struct SiteCardResolver {
    let catalog: CardCatalog

    func id(of card: SiteCard) -> Int? {
        if let key = card.cardId {
            if let id = catalog.id(key: key.replacingOccurrences(of: "_", with: "-")) { return id }
            if let id = catalog.id(key: key) { return id }
        }
        guard let name = card.name else { return nil }
        return catalog.id(named: name.replacingOccurrences(of: ": ", with: " - "))
    }

    func ids(of cards: [SiteCard]?) -> [Int] {
        (cards ?? []).compactMap(id(of:))
    }

    func unknownNames(in cards: [SiteCard]) -> [String] {
        cards.filter { !$0.isHidden && id(of: $0) == nil }.map { $0.name ?? $0.cardId ?? $0.id }
    }
}
