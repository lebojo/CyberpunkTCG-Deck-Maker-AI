import Foundation

struct SiteOpponentDeck {
    let catalog: CardCatalog

    func choose(seen: [Int], explicitPath: String?, directory: String?, fallback: DeckList) -> (deck: DeckList, origin: String) {
        if let explicitPath, let deck = try? DeckList.load(path: explicitPath, catalog: catalog), deck.problems.isEmpty {
            return (deck, "deck adverse fourni")
        }
        guard !seen.isEmpty else { return (fallback, "aucune carte adverse vue : miroir de notre deck") }
        if let directory, let best = bestMatch(seen: seen, in: directory) {
            return (best, "deck adverse supposé : \(best.name)")
        }
        return (generic(seen: seen, fallback: fallback), "deck adverse générique aux couleurs vues")
    }

    func bestMatch(seen: [Int], in directory: String) -> DeckList? {
        var best: (deck: DeckList, score: Int)?
        for path in deckPaths(in: directory) {
            guard let deck = try? DeckList.load(path: path, catalog: catalog), deck.problems.isEmpty else { continue }
            let score = overlap(seen, deck.allCards)
            if score > (best?.score ?? 0) { best = (deck, score) }
        }
        return best?.deck
    }

    func overlap(_ seen: [Int], _ cards: [Int]) -> Int {
        var remaining = cards
        var count = 0
        for id in seen {
            guard let index = remaining.firstIndex(of: id) else { continue }
            remaining.remove(at: index)
            count += 1
        }
        return count
    }

    func deckPaths(in directory: String) -> [String] {
        guard let enumerator = FileManager.default.enumerator(atPath: directory) else { return [] }
        return enumerator.compactMap { $0 as? String }
            .filter { $0.hasSuffix(".txt") && !$0.hasPrefix(".") }
            .sorted()
            .map { (directory as NSString).appendingPathComponent($0) }
    }

    func generic(seen: [Int], fallback: DeckList) -> DeckList {
        let colors = Set(seen.compactMap { catalog.data[$0].color })
        let seenLegends = seen.filter { catalog.data[$0].kind == .legend }
        let otherLegends = catalog.data.indices.filter { catalog.data[$0].kind == .legend && colors.contains(catalog.data[$0].color ?? .red) && !seenLegends.contains($0) }
        let legends = Array((seenLegends + otherLegends).prefix(3))
        let pool = catalog.data.indices.filter { catalog.data[$0].kind != .legend && colors.contains(catalog.data[$0].color ?? .red) }
        guard legends.count == 3, !pool.isEmpty else { return fallback }
        var main = seen.filter { catalog.data[$0].kind != .legend }
        var index = 0
        while main.count < 40 {
            main.append(pool[index % pool.count])
            index += 1
        }
        return DeckList(name: "générique", legends: legends, main: main)
    }

    static func decksDirectory(near deckPath: String) -> String? {
        var url = URL(fileURLWithPath: deckPath).deletingLastPathComponent()
        for _ in 0..<6 {
            if url.lastPathComponent == "Decks" { return url.path }
            let candidate = url.appendingPathComponent("Decks")
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: candidate.path, isDirectory: &isDirectory), isDirectory.boolValue { return candidate.path }
            url.deleteLastPathComponent()
        }
        return nil
    }
}
