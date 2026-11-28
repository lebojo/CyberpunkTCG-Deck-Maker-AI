import Foundation
import Observation
import SimCore

@Observable
final class DeckLibrary {
    static let bundledFolders: [(folder: String, label: String)] = [
        ("Decks", ""),
        ("Regression/decks", "Régression"),
    ]
    static let importedLabel = "Importés"

    private(set) var entries: [DeckEntry] = []
    var importError: String?
    private let catalog: CardCatalog

    init(catalog: CardCatalog) {
        self.catalog = catalog
        entries = loadBundled() + loadImported()
    }

    var groups: [String] {
        var seen: [String] = []
        for entry in entries where !seen.contains(entry.group) { seen.append(entry.group) }
        return seen
    }

    func entries(in group: String) -> [DeckEntry] {
        entries.filter { $0.group == group }
    }

    func entry(_ id: DeckEntry.ID) -> DeckEntry? {
        entries.first { $0.id == id }
    }

    func importDecks(from urls: [URL]) {
        var failures: [String] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                let text = try String(contentsOf: url, encoding: .utf8)
                try FileManager.default.createDirectory(at: importFolder, withIntermediateDirectories: true)
                try text.write(to: importFolder.appendingPathComponent(url.lastPathComponent), atomically: true, encoding: .utf8)
            } catch {
                failures.append(url.lastPathComponent)
            }
        }
        importError = failures.isEmpty ? nil : "Import impossible : " + failures.joined(separator: ", ")
        entries = loadBundled() + loadImported()
    }

    private var importFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("ImportedDecks", isDirectory: true)
    }

    private func loadBundled() -> [DeckEntry] {
        guard let resources = Bundle.main.resourceURL else { return [] }
        return Self.bundledFolders.flatMap { folder, label in
            load(root: resources.appendingPathComponent(folder, isDirectory: true), label: label, idPrefix: folder)
        }
    }

    var gauntletOpponents: [DeckEntry] {
        entries.filter { $0.isValid && $0.isGauntletOpponent }
    }

    static func source(in text: String) -> String? {
        text.split(whereSeparator: \.isNewline)
            .first { $0.hasPrefix("# Source:") }
            .map { $0.dropFirst("# Source:".count).trimmingCharacters(in: .whitespaces).lowercased() }
    }

    private func loadImported() -> [DeckEntry] {
        load(root: importFolder, label: Self.importedLabel, idPrefix: "imported")
    }

    private func load(root: URL, label: String, idPrefix: String) -> [DeckEntry] {
        guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return [] }
        let files = enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "txt" }
        let rootPath = root.standardizedFileURL.path
        return files.compactMap { file -> DeckEntry? in
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
            let relative = String(file.standardizedFileURL.path.dropFirst(rootPath.count + 1))
            let subfolder = (relative as NSString).deletingLastPathComponent
            let group = subfolder.isEmpty ? label : label.isEmpty ? subfolder : "\(label) · \(subfolder)"
            let fallback = file.deletingPathExtension().lastPathComponent
            let deck = DeckList.parse(text: text, fallbackName: fallback, catalog: catalog)
            return DeckEntry(id: "\(idPrefix)/\(relative)", group: group, deck: deck, source: Self.source(in: text))
        }
        .sorted { ($0.group, $0.id) < ($1.group, $1.id) }
    }
}
