import Foundation
import Observation
import SimCore

@Observable
final class DeckLibrary {
    static let importedGroup = "Importés"
    static let customGroup = "Mes decks"
    static let bundledSource = DeckSource.meta

    private(set) var entries: [DeckEntry] = []
    private(set) var errorMessage: String?
    let storageWarning: String?
    private let catalog: CardCatalog
    private let repository: DeckRepository

    init(catalog: CardCatalog, repository: DeckRepository, storageWarning: String? = nil) {
        self.catalog = catalog
        self.repository = repository
        self.storageWarning = storageWarning
        reload()
        syncBundledDecks(restoring: false)
        if storageWarning == nil { migrateLegacyImports() }
    }

    var groups: [String] {
        var seen: [String] = []
        for entry in entries where !seen.contains(entry.group) { seen.append(entry.group) }
        return seen
    }

    var gauntletOpponents: [DeckEntry] {
        entries.filter { $0.isValid && $0.isGauntletOpponent }
    }

    var allFiles: [DeckTextFile] {
        entries.map { file(for: $0.draft) }
    }

    func entries(in group: String) -> [DeckEntry] {
        entries.filter { $0.group == group }
    }

    func entry(_ id: DeckEntry.ID) -> DeckEntry? {
        entries.first { $0.id == id }
    }

    func deck(for draft: DeckDraft) -> DeckList {
        DeckList.parse(text: DeckTextCodec.encode(draft, catalog: catalog), fallbackName: draft.name, catalog: catalog)
    }

    func file(for draft: DeckDraft) -> DeckTextFile {
        DeckTextFile(draft: draft, catalog: catalog)
    }

    func clearError() {
        errorMessage = nil
    }

    @discardableResult
    func saveEdits(_ draft: DeckDraft) -> Bool {
        var edited = draft
        edited.bundle?.isEdited = true
        return save([edited])
    }

    func duplicate(_ id: DeckEntry.ID) {
        guard let entry = entry(id) else { return }
        save([entry.draft.duplicate()])
    }

    func delete(_ ids: [DeckEntry.ID]) {
        errorMessage = nil
        do {
            try repository.delete(ids: ids)
            entries.removeAll { ids.contains($0.id) }
        } catch {
            errorMessage = "Suppression impossible : \(error.localizedDescription)"
        }
    }

    func importDecks(from urls: [URL]) {
        var failures: [String] = []
        var drafts: [DeckDraft] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let text = try? String(contentsOf: url, encoding: .utf8), let draft = importedDraft(from: text, fallbackName: url.deletingPathExtension().lastPathComponent, pending: drafts) {
                drafts.removeAll { $0.id == draft.id }
                drafts.append(draft)
            } else {
                failures.append(url.lastPathComponent)
            }
        }
        if save(drafts), !failures.isEmpty {
            errorMessage = "Import impossible : " + failures.joined(separator: ", ")
        }
    }

    func importDeck(text: String) -> DeckDraft? {
        guard let draft = importedDraft(from: text, fallbackName: "Deck collé", pending: []) else {
            errorMessage = "Aucune carte reconnue dans le texte collé."
            return nil
        }
        return save([draft]) ? draft : nil
    }

    func restoreBundledDecks() {
        syncBundledDecks(restoring: true)
    }

    @discardableResult
    private func save(_ drafts: [DeckDraft]) -> Bool {
        errorMessage = nil
        guard !drafts.isEmpty else { return true }
        do {
            try repository.upsert(drafts)
        } catch {
            errorMessage = "Enregistrement impossible : \(error.localizedDescription)"
            return false
        }
        for draft in drafts {
            let entry = makeEntry(draft)
            if let index = entries.firstIndex(where: { $0.id == draft.id }) {
                entries[index] = entry
            } else {
                entries.append(entry)
            }
        }
        entries.sort { $0.precedes($1) }
        return true
    }

    private func importedDraft(from text: String, fallbackName: String, pending: [DeckDraft]) -> DeckDraft? {
        var draft = DeckTextCodec.decode(text, id: UUID().uuidString, group: Self.importedGroup, fallbackName: fallbackName, catalog: catalog)
        guard !draft.legends.isEmpty || !draft.main.isEmpty else { return nil }
        let candidates = pending + entries.map(\.draft)
        if let existing = candidates.first(where: { $0.bundle == nil && $0.name == draft.name }) {
            draft.id = existing.id
            draft.group = existing.group
        }
        return draft
    }

    private func reload() {
        do {
            entries = try repository.fetchAll().map(makeEntry).sorted { $0.precedes($1) }
        } catch {
            errorMessage = "Lecture des decks impossible : \(error.localizedDescription)"
        }
    }

    private func syncBundledDecks(restoring: Bool) {
        let states: [DeckDraft.ID: BundledDeckState]
        do {
            states = try repository.bundledStates()
        } catch {
            errorMessage = "Lecture des decks impossible : \(error.localizedDescription)"
            return
        }
        let bundled = BundledDeckLoader.bundledFiles().filter { DeckTextCodec.source(in: $0.text) == Self.bundledSource }
        let bundledIds = Set(bundled.map(\.file.id))
        purge(states.filter { !bundledIds.contains($0.key) && !$0.value.isEdited }.map(\.key))
        let drafts = bundled.compactMap { loaded -> DeckDraft? in
            let checksum = loaded.checksum
            guard needsSync(states[loaded.file.id], checksum: checksum, restoring: restoring) else { return nil }
            var draft = BundledDeckLoader.draft(from: loaded, catalog: catalog)
            draft.bundle = BundleStamp(checksum: checksum, isEdited: false)
            return draft
        }
        save(drafts)
    }

    private func purge(_ ids: [DeckDraft.ID]) {
        guard !ids.isEmpty else { return }
        do {
            try repository.purge(ids: ids)
            entries.removeAll { ids.contains($0.id) }
        } catch {
            errorMessage = "Nettoyage des decks impossible : \(error.localizedDescription)"
        }
    }

    private func needsSync(_ state: BundledDeckState?, checksum: String, restoring: Bool) -> Bool {
        guard let state else { return true }
        if restoring { return state.isRemoved || state.isEdited || state.checksum != checksum }
        return !state.isRemoved && !state.isEdited && state.checksum != checksum
    }

    private func migrateLegacyImports() {
        let files = BundledDeckLoader.legacyImportedFiles()
        guard !files.isEmpty else { return }
        let known = Set(entries.map(\.id))
        let drafts = files.map { BundledDeckLoader.draft(from: $0, catalog: catalog) }.filter { !known.contains($0.id) }
        if save(drafts) { BundledDeckLoader.archiveLegacyImports() }
    }

    private func makeEntry(_ draft: DeckDraft) -> DeckEntry {
        DeckEntry(draft: draft, deck: deck(for: draft))
    }
}
