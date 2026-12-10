import SwiftUI
import AppKit

struct Card: Decodable {
    let canonicalName: String
    let printNumber: String
    let kind: String
}

struct Catalog: Decodable {
    let cards: [Card]

    static func load() throws -> Catalog {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/SimCore/Resources/cards.json")
        return try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
    }
}

struct ImportError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct Conversion {
    let deck: String
    let sideboard: String

    init(input: String, name: String, catalog: Catalog) throws {
        let kinds = ["Legends": "Legend", "Units": "Unit", "Gears": "Gear", "Programs": "Program"]
        var title = ""
        var section = ""
        var expected: [String: Int] = [:]
        var counts: [String: Int] = [:]
        var rows: [String: [String]] = [:]

        for (index, raw) in input.components(separatedBy: .newlines).enumerated() {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("# ") {
                title = String(line.dropFirst(2))
            } else if line.hasPrefix("//") {
                let header = line.dropFirst(2).trimmingCharacters(in: .whitespaces)
                let parts = header.split(separator: " ", maxSplits: 1)
                section = parts.first.map(String.init) ?? ""
                guard kinds[section] != nil || section == "Sideboard" else {
                    throw ImportError("Section inconnue à la ligne \(index + 1) : \(header)")
                }
                if parts.count == 2 {
                    let count = parts[1]
                    guard count.first == "(", count.last == ")", let total = Int(count.dropFirst().dropLast()), total >= 0 else {
                        throw ImportError("Total illisible à la ligne \(index + 1).")
                    }
                    expected[section] = total
                }
            } else {
                let parts = line.split(maxSplits: 1, whereSeparator: \.isWhitespace)
                guard !section.isEmpty, parts.count == 2, let qty = Int(parts[0]), (1...50).contains(qty) else {
                    throw ImportError("Entrée illisible à la ligne \(index + 1) : \(line)")
                }
                let fullName = parts[1].replacingOccurrences(of: ": ", with: " — ")
                    .replacingOccurrences(of: "’", with: "'")
                guard let card = catalog.cards.first(where: { $0.canonicalName.caseInsensitiveCompare(fullName) == .orderedSame }) else {
                    throw ImportError("Carte inconnue à la ligne \(index + 1) : \(parts[1])")
                }
                guard section == "Sideboard" || (card.kind == kinds[section] && (section != "Legends" || qty == 1)) else {
                    throw ImportError("Type ou quantité incorrecte à la ligne \(index + 1) : \(line)")
                }
                rows[section, default: []].append("\(qty)x \(card.printNumber) \(card.canonicalName)")
                counts[section, default: 0] += qty
            }
        }
        for (section, total) in expected where counts[section, default: 0] != total {
            throw ImportError("\(section) annonce \(total) cartes et en contient \(counts[section, default: 0]).")
        }
        let override = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !override.isEmpty { title = override }
        guard !title.isEmpty else { throw ImportError("Indique le nom du deck.") }
        let mainSections = ["Units", "Gears", "Programs"]
        let mainCount = mainSections.reduce(0) { $0 + counts[$1, default: 0] }
        guard counts["Legends"] == 3, (40...50).contains(mainCount) else {
            throw ImportError("Le deck doit contenir 3 légendes et 40 à 50 cartes principales.")
        }
        let header = ["# Name: \(title)", "# Source: community", "", "# Legends"]
        let main = mainSections.flatMap { rows[$0, default: []] }
        deck = (header + rows["Legends", default: []] + ["", "# Main Deck"] + main).joined(separator: "\n") + "\n"
        let reserve = rows["Sideboard", default: []]
        sideboard = reserve.isEmpty ? "" : (["# Sideboard (\(counts["Sideboard", default: 0])) for \(title)"] + reserve).joined(separator: "\n") + "\n"
    }
}

struct ConverterView: View {
    @State private var input = ""
    @State private var name = ""
    @State private var message = ""
    @State private var result: Conversion?

    var body: some View {
        VStack(alignment: .leading) {
            TextField("Nom du deck (facultatif)", text: $name)
            Text("Liste Choombattler")
            TextEditor(text: $input).font(.body.monospaced())
            HStack {
                Button("Convertir") {
                    do {
                        result = try Conversion(input: input, name: name, catalog: Catalog.load())
                        message = ""
                    } catch {
                        message = error.localizedDescription
                    }
                }
                if let result {
                    Button("Copier le deck (.txt)") { copy(result.deck) }
                    if !result.sideboard.isEmpty {
                        Button("Copier la réserve (.sideboard)") { copy(result.sideboard) }
                    }
                }
            }
            if !message.isEmpty { Text(message) }
        }
        .padding().frame(minWidth: 520, minHeight: 360)
        .onChange(of: input) { reset() }
        .onChange(of: name) { reset() }
    }

    private func reset() {
        result = nil
        message = ""
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        message = "Copié."
    }
}

struct ConverterApp: App {
    var body: some Scene {
        Window("Convertisseur Choombattler", id: "converter") { ConverterView() }
    }
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.isEmpty {
    NSApplication.shared.setActivationPolicy(.regular)
    ConverterApp.main()
} else {
    do {
        guard arguments.count <= 2, ["--deck", "--sideboard"].contains(arguments[0]) else {
            throw ImportError("Usage : swift Choombattler.swift [--deck|--sideboard [nom]] < liste.txt")
        }
        let input = String(decoding: FileHandle.standardInput.readDataToEndOfFile(), as: UTF8.self)
        let result = try Conversion(input: input, name: arguments.dropFirst().first ?? "", catalog: Catalog.load())
        print(arguments[0] == "--deck" ? result.deck : result.sideboard, terminator: "")
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}
