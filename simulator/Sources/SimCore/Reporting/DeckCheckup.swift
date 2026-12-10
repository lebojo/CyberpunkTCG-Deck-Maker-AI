import Foundation

public struct DeckCheckup: Sendable, Codable {
    public struct Opponent: Sendable, Codable, Identifiable {
        public let id: Int
        public let name: String
        public let colors: String
        public let score: Double
        public let games: Int
    }

    public struct ColorGroup: Sendable, Codable, Identifiable {
        public let id: String
        public let decks: Int
        public let games: Int
        public let score: Double
        public let margin: Double
    }

    public struct Card: Sendable, Codable, Identifiable {
        public let id: Int
        public let key: String
        public let name: String
        public let copies: Int
        public let drawnRate: Double
        public let playedRate: Double?
        public let soldRate: Double?
        public let stuckRate: Double?
        public let delta: Double?
    }

    public struct Legend: Sendable, Codable, Identifiable {
        public let id: Int
        public let key: String
        public let name: String
        public let calledRate: Double
        public let averageCallTurn: Double?
        public let goSoloRate: Double
        public let abilityUsesPerGame: Double
        public let callImpact: Double?
        public let callSwingRate: Double?
        public let abilityImpact: Double?
        public let abilitySwingRate: Double?
    }

    public struct Combo: Sendable, Codable, Identifiable {
        public let first: Int
        public let second: Int
        public let firstKey: String
        public let secondKey: String
        public let firstName: String
        public let secondName: String
        public let synergy: Double
        public let margin: Double
        public let gamesTogether: Int

        public var id: Int { CardUsageStats.pairKey(first, second) }
    }

    public static let minimumComboCell = 30
    public static let comboCount = 8

    public let deckName: String
    public let colors: String
    public let games: Int
    public let score: Double
    public let margin: Double
    public let opponents: [Opponent]
    public let colorGroups: [ColorGroup]
    public let cards: [Card]
    public let legends: [Legend]
    public let combos: [Combo]
    public let antiCombos: [Combo]

    public init(deck: DeckList, opponents: [DeckList], duels: [DuelStats], catalog: CardCatalog) {
        var stats = CardUsageStats()
        for duel in duels { stats.merge(duel.cardsA) }
        let average = Report.gauntletAverage(duels)
        deckName = deck.name
        colors = Self.colorCode(of: deck, catalog: catalog)
        games = duels.reduce(0) { $0 + $1.games }
        score = average.score
        margin = average.margin
        let rows = zip(opponents, duels).enumerated().map { index, pair in
            Opponent(id: index, name: pair.0.name, colors: Self.colorCode(of: pair.0, catalog: catalog), score: pair.1.scoreA, games: pair.1.games)
        }
        self.opponents = rows.sorted { $0.score < $1.score }
        colorGroups = Self.groups(rows: rows, duels: duels)
        cards = Self.cards(deck: deck, stats: stats, catalog: catalog)
        legends = Self.legends(deck: deck, stats: stats, catalog: catalog)
        let pairs = Self.combos(deck: deck, stats: stats, catalog: catalog)
        combos = Array(pairs.filter { $0.synergy - $0.margin > 0 }.sorted { $0.synergy - $0.margin > $1.synergy - $1.margin }.prefix(Self.comboCount))
        antiCombos = Array(pairs.filter { $0.synergy + $0.margin < 0 }.sorted { $0.synergy + $0.margin < $1.synergy + $1.margin }.prefix(Self.comboCount))
    }

    public static let highlighted = 3

    public var weaknesses: [ColorGroup] { Array(colorGroups.filter { $0.score < score }.prefix(Self.highlighted)) }
    public var strengths: [ColorGroup] { Array(colorGroups.filter { $0.score > score }.reversed().prefix(Self.highlighted)) }

    public static func colorCode(of deck: DeckList, catalog: CardCatalog) -> String {
        let order: [CardColor] = [.yellow, .red, .blue, .green]
        let colors = deck.legends.compactMap { catalog.data[$0].color }
        let counted = order.map { color in (color, colors.filter { $0 == color }.count) }.filter { $0.1 > 0 }
        let sorted = counted.enumerated().sorted { ($0.element.1, -$0.offset) > ($1.element.1, -$1.offset) }.map(\.element)
        return sorted.map { String(repeating: String($0.0.rawValue.prefix(1)), count: $0.1) }.joined()
    }

    static func groups(rows: [Opponent], duels: [DuelStats]) -> [ColorGroup] {
        let byCode = Dictionary(grouping: rows.indices, by: { rows[$0].colors })
        return byCode.map { code, indices in
            let average = Report.gauntletAverage(indices.map { duels[$0] })
            return ColorGroup(id: code, decks: indices.count, games: indices.reduce(0) { $0 + duels[$1].games }, score: average.score, margin: average.margin)
        }
        .sorted { $0.score < $1.score }
    }

    static func share(_ part: Int, _ whole: Int) -> Double? {
        whole == 0 ? nil : Double(part) / Double(whole)
    }

    static func cards(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> [Card] {
        CardUsageReport.mainRows(deck: deck, stats: stats, catalog: catalog).map { row in
            let line = row.line
            return Card(id: row.cardId, key: catalog.data[row.cardId].key, name: row.name, copies: row.copies,
                        drawnRate: share(line.seen.games, stats.all.games) ?? 0,
                        playedRate: share(line.played.games, line.seen.games),
                        soldRate: share(line.sold.games, line.seen.games),
                        stuckRate: share(line.stuck.games, line.seen.games),
                        delta: CardUsageReport.difference(line.early.winRate, stats.withoutRate(line.early)))
        }
        .sorted { ($0.delta ?? -.infinity, $1.name) > ($1.delta ?? -.infinity, $0.name) }
    }

    static func legends(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> [Legend] {
        let games = max(1, stats.all.games)
        return CardUsageReport.legendRows(deck: deck, stats: stats, catalog: catalog).map { row in
            let line = row.line
            return Legend(id: row.cardId, key: catalog.data[row.cardId].key, name: row.name,
                          calledRate: Double(line.called.games) / Double(games),
                          averageCallTurn: line.averageCallTurn,
                          goSoloRate: Double(line.wentSolo.games) / Double(games),
                          abilityUsesPerGame: Double(line.abilityUses) / Double(games),
                          callImpact: line.callImpact.average,
                          callSwingRate: line.callImpact.swingRate,
                          abilityImpact: line.abilityImpact.average,
                          abilitySwingRate: line.abilityImpact.swingRate)
        }
    }

    struct Cell {
        let games: Int
        let score: Double

        var rate: Double { score / Double(games) }
        var variance: Double { rate * (1 - rate) / Double(games) }
    }

    static func combos(deck: DeckList, stats: CardUsageStats, catalog: CardCatalog) -> [Combo] {
        let ids = Array(Set(deck.main)).sorted()
        var result: [Combo] = []
        for (offset, first) in ids.enumerated() {
            for second in ids[(offset + 1)...] {
                let both = stats.pair(first, second)
                let a = stats.line(first).early
                let b = stats.line(second).early
                let cells = [
                    Cell(games: both.games, score: both.score),
                    Cell(games: a.games - both.games, score: a.score - both.score),
                    Cell(games: b.games - both.games, score: b.score - both.score),
                    Cell(games: stats.all.games - a.games - b.games + both.games, score: stats.all.score - a.score - b.score + both.score),
                ]
                guard cells.allSatisfy({ $0.games >= minimumComboCell }) else { continue }
                let synergy = cells[0].rate - cells[1].rate - cells[2].rate + cells[3].rate
                let margin = 1.96 * cells.reduce(0) { $0 + $1.variance }.squareRoot()
                result.append(Combo(first: first, second: second, firstKey: catalog.data[first].key, secondKey: catalog.data[second].key, firstName: catalog.data[first].name, secondName: catalog.data[second].name, synergy: synergy, margin: margin, gamesTogether: both.games))
            }
        }
        return result
    }
}
