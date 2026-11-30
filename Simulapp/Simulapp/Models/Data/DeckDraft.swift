import Foundation

nonisolated struct DeckDraft: Identifiable, Hashable, Sendable {
    static let legendCount = 3
    static let mainRange = 40...50
    static let maxCopies = 50

    var id: String
    var name: String
    var group: String
    var source: DeckSource
    var legends: [String]
    var main: [DeckCardLine]
    var bundle: BundleStamp?

    static func blank(in group: String) -> DeckDraft {
        DeckDraft(id: UUID().uuidString, name: "Nouveau deck", group: group, source: .none, legends: [], main: [])
    }

    var mainCount: Int {
        main.reduce(0) { $0 + $1.quantity }
    }

    var hasName: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var canAddLegend: Bool {
        legends.count < Self.legendCount
    }

    var fileName: String {
        let cleaned = name.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined(separator: "-")
        return (cleaned.isEmpty ? "Deck" : cleaned) + ".txt"
    }

    func canAddCopy(of card: String) -> Bool {
        quantity(of: card) < Self.maxCopies
    }

    func quantity(of card: String) -> Int {
        main.first { $0.name == card }?.quantity ?? 0
    }

    func duplicate() -> DeckDraft {
        var copy = self
        copy.id = UUID().uuidString
        copy.name = name + " (copie)"
        copy.bundle = nil
        return copy
    }

    mutating func addMain(_ card: String, quantity: Int = 1) {
        if let index = main.firstIndex(where: { $0.name == card }) {
            main[index].quantity += quantity
        } else {
            main.append(DeckCardLine(name: card, quantity: quantity))
            main.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }

    mutating func removeOneMain(_ card: String) {
        guard let index = main.firstIndex(where: { $0.name == card }) else { return }
        main[index].quantity -= 1
        if main[index].quantity <= 0 { main.remove(at: index) }
    }

    mutating func toggleLegend(_ card: String) {
        if let index = legends.firstIndex(of: card) {
            legends.remove(at: index)
        } else if canAddLegend {
            legends.append(card)
        }
    }
}
