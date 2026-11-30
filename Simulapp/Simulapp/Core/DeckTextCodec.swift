import Foundation
import SimCore

nonisolated enum DeckTextCodec {
    private static let namePrefix = "# Name:"
    private static let sourcePrefix = "# Source:"
    private static let unknownNumber = "000"

    static func encode(_ draft: DeckDraft, catalog: CardCatalog) -> String {
        var lines = ["\(namePrefix) \(draft.name)"]
        if draft.source != .none { lines.append("\(sourcePrefix) \(draft.source.text)") }
        lines += ["", "# Legends"] + draft.legends.map { line(quantity: 1, name: $0, catalog: catalog) }
        lines += ["", "# Main Deck"] + draft.main.map { line(quantity: $0.quantity, name: $0.name, catalog: catalog) }
        return lines.joined(separator: "\n") + "\n"
    }

    static func source(in text: String) -> DeckSource {
        let line = text.split(whereSeparator: \.isNewline).first { $0.trimmingCharacters(in: .whitespaces).hasPrefix(sourcePrefix) }
        return DeckSource(text: line.map { value(of: $0.trimmingCharacters(in: .whitespaces), after: sourcePrefix) })
    }

    static func decode(_ text: String, id: String, group: String, fallbackName: String, catalog: CardCatalog) -> DeckDraft {
        var draft = DeckDraft(id: id, name: fallbackName, group: group, source: .none, legends: [], main: [])
        var inLegends = false
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix(namePrefix) {
                draft.name = value(of: line, after: namePrefix)
            } else if line.hasPrefix(sourcePrefix) {
                draft.source = DeckSource(text: value(of: line, after: sourcePrefix))
            } else if line.hasPrefix("# Legends") {
                inLegends = true
            } else if line.hasPrefix("# Main") {
                inLegends = false
            } else if let entry = entry(in: line) {
                let name = canonicalName(entry.name, catalog: catalog)
                if inLegends {
                    if !draft.legends.contains(name) { draft.legends.append(name) }
                } else {
                    draft.addMain(name, quantity: entry.quantity)
                }
            }
        }
        return draft
    }

    private static func line(quantity: Int, name: String, catalog: CardCatalog) -> String {
        let number = catalog.id(named: name).flatMap { catalog.data[$0].printNumber } ?? unknownNumber
        return "\(quantity)x \(number) \(name)"
    }

    private static func value(of line: String, after prefix: String) -> String {
        line.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces)
    }

    private static func entry(in line: String) -> (quantity: Int, name: String)? {
        let parts = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        guard parts.count == 3, parts[0].hasSuffix("x"), let quantity = Int(parts[0].dropLast()), quantity > 0 else { return nil }
        return (quantity, String(parts[2]))
    }

    private static func canonicalName(_ name: String, catalog: CardCatalog) -> String {
        catalog.id(named: name).map { catalog.data[$0].canonicalName } ?? name
    }
}
