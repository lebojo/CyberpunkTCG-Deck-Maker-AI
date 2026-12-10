import Foundation
import SimCore
import SimRunner
import SimTerminal

func writeMarkdown(_ content: String?, to path: String?) {
    guard let content, let path else { return }
    do {
        try content.write(toFile: path, atomically: true, encoding: .utf8)
        print("\nTableau Markdown écrit dans \(path)")
    } catch {
        print("Impossible d'écrire \(path) : \(error)")
    }
}

func run() async throws {
    let options = try OptionParser.parse(Array(CommandLine.arguments.dropFirst()))
    let catalog = try CardCatalog.embedded()
    if options.coverage {
        print(CoverageReport.text(catalog))
        if options.deckPaths.isEmpty { return }
        print("")
    }
    let decks = try options.deckPaths.map { try DeckList.load(path: $0, catalog: catalog) }
    if let message = DeckList.validationError(for: decks) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
    let missing = CoverageReport.missingCards(in: decks, catalog: catalog)
    if !missing.isEmpty {
        print("Cartes sans effet implémenté (jouées comme des cartes sans texte) : " + missing.joined(separator: ", "))
    }
    guard decks.count >= 2 else { return }

    let runner = SimulationRunner(options: options, decks: decks, catalog: catalog)
    let start = Date()
    let tracker = runner.makeTracker()
    let live = options.live ? tracker.map { LiveDisplay.start(tracker: $0) } : nil
    let report = try await runner.run(tracker: tracker)
    live?.stop()
    print(report.text)
    guard runner.kind != .trace else { return }
    writeMarkdown(report.markdown, to: options.markdownPath)
    if case .improve(let checkup) = report.result, let path = options.jsonPath {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(checkup).write(to: URL(fileURLWithPath: path))
    }
    print(String(format: "\n(%.1f s)", Date().timeIntervalSince(start)))
}

do {
    try await run()
} catch {
    print(error)
    exit(1)
}
