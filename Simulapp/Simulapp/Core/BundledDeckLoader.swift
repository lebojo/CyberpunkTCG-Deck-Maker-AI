import CryptoKit
import Foundation
import SimCore

enum BundledDeckLoader {
    struct File {
        let id: String
        let url: URL
        let group: String
    }

    struct Loaded {
        let file: File
        let text: String

        var checksum: String {
            SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
        }
    }

    private static let bundledFolder = "Decks"

    private static var legacyImportFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("ImportedDecks", isDirectory: true)
    }

    private static var archivedLegacyImportFolder: URL {
        legacyImportFolder.deletingLastPathComponent().appendingPathComponent("ImportedDecks-migrated", isDirectory: true)
    }

    static func bundledFiles() -> [Loaded] {
        guard let resources = Bundle.main.resourceURL else { return [] }
        return files(in: resources.appendingPathComponent(bundledFolder, isDirectory: true), label: "", idPrefix: bundledFolder).compactMap(load)
    }

    static func legacyImportedFiles() -> [Loaded] {
        files(in: legacyImportFolder, label: DeckLibrary.importedGroup, idPrefix: "imported").compactMap(load)
    }

    static func archiveLegacyImports() {
        try? FileManager.default.moveItem(at: legacyImportFolder, to: archivedLegacyImportFolder)
    }

    static func draft(from loaded: Loaded, catalog: CardCatalog) -> DeckDraft {
        DeckTextCodec.decode(loaded.text, id: loaded.file.id, group: loaded.file.group, fallbackName: loaded.file.url.deletingPathExtension().lastPathComponent, catalog: catalog)
    }

    private static func load(_ file: File) -> Loaded? {
        (try? String(contentsOf: file.url, encoding: .utf8)).map { Loaded(file: file, text: $0) }
    }

    private static func files(in root: URL, label: String, idPrefix: String) -> [File] {
        guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return [] }
        let rootPath = root.standardizedFileURL.path
        return enumerator.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "txt" }
            .map { url in
                let relative = String(url.standardizedFileURL.path.dropFirst(rootPath.count + 1))
                let subfolder = (relative as NSString).deletingLastPathComponent
                let group = subfolder.isEmpty ? label : label.isEmpty ? subfolder : "\(label) · \(subfolder)"
                return File(id: "\(idPrefix)/\(relative)", url: url, group: group)
            }
    }
}
