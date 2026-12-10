import Foundation
import SimCore

struct Arguments {
    var mode = ""
    var decksFile: String?
    var pairsFile: String?
    var output: String?
    var games = 1000
    var start = 0
    var seed: UInt64 = 1
    var depth = 5
    var depthB: Int?
    var tweaks: [AITweaks] = []
    var tweaksB: AITweaks = .standard
    var workers = ProcessInfo.processInfo.activeProcessorCount
    var batch = 1000
    var perPair = false
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let usage = """
Usage :
  ValueData record --decks liste.txt --out positions.bin [--games N] [--start K] [--seed S] [--depth D] [--tweaks L]... [--workers N]
  ValueData arena --pairs paires.tsv [--games N] [--seed S] [--depth D] [--depth-b D] [--tweaks L] [--tweaks-b L] [--per-pair]
"""

func parse(_ raw: [String]) -> Arguments {
    var arguments = Arguments()
    var iterator = raw.makeIterator()
    arguments.mode = iterator.next() ?? ""
    func value(_ name: String) -> String {
        guard let next = iterator.next() else { fail("\(name) attend une valeur") }
        return next
    }
    func number(_ name: String) -> Int {
        guard let parsed = Int(value(name)), parsed >= 0 else { fail("\(name) attend un entier") }
        return parsed
    }
    func tweaks(_ name: String) -> AITweaks {
        guard let parsed = AITweaks.parse(value(name)) else { fail("\(name) : réglages inconnus") }
        return parsed
    }
    while let argument = iterator.next() {
        switch argument {
        case "--decks": arguments.decksFile = value(argument)
        case "--pairs": arguments.pairsFile = value(argument)
        case "--out": arguments.output = value(argument)
        case "--games": arguments.games = number(argument)
        case "--start": arguments.start = number(argument)
        case "--seed": arguments.seed = UInt64(number(argument))
        case "--depth": arguments.depth = number(argument)
        case "--depth-b": arguments.depthB = number(argument)
        case "--workers": arguments.workers = max(1, number(argument))
        case "--batch": arguments.batch = max(1, number(argument))
        case "--tweaks": arguments.tweaks.append(tweaks(argument))
        case "--tweaks-b": arguments.tweaksB = tweaks(argument)
        case "--per-pair": arguments.perPair = true
        default: fail("option inconnue \(argument)\n" + usage)
        }
    }
    return arguments
}

func lines(_ path: String) -> [String] {
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { fail("lecture impossible : \(path)") }
    return text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty && !$0.hasPrefix("#") }
}

func loadDeck(_ path: String, catalog: CardCatalog) -> DeckList {
    guard let deck = try? DeckList.load(path: path, catalog: catalog) else { fail("deck illisible : \(path)") }
    if let message = DeckList.validationError(for: [deck]) { fail(message) }
    return deck
}

func record(_ arguments: Arguments, catalog: CardCatalog) async {
    guard let decksFile = arguments.decksFile, let output = arguments.output else { fail(usage) }
    let decks = lines(decksFile).map { loadDeck($0, catalog: catalog) }
    let policies = (arguments.tweaks.isEmpty ? [AITweaks.standard] : arguments.tweaks).map { Policy(depth: arguments.depth, tweaks: $0) }
    if !FileManager.default.fileExists(atPath: output) { FileManager.default.createFile(atPath: output, contents: nil) }
    guard let handle = FileHandle(forWritingAtPath: output) else { fail("écriture impossible : \(output)") }
    handle.seekToEndOfFile()
    let clock = Date()
    var start = arguments.start
    let end = arguments.start + arguments.games
    var positions = 0
    var wins = [0, 0]
    while start < end {
        let range = start..<min(end, start + arguments.batch)
        let batch = await PositionRecorder.record(catalog: catalog, decks: decks, games: range, seed: arguments.seed, policies: policies, workers: arguments.workers)
        handle.write(batch.rows)
        positions += batch.positions
        wins[0] += batch.winsBySeat[0]
        wins[1] += batch.winsBySeat[1]
        start = range.upperBound
        print(String(format: "%d/%d parties, %d positions, %.0f s", start - arguments.start, arguments.games, positions, Date().timeIntervalSince(clock)))
    }
    handle.closeFile()
    print("ligne de \(PositionRecorder.rowSize) octets : u32 partie, f32 résultat, u16 deck, u16 deck adverse, f32 évaluation manuelle, \(PositionRecorder.denseCount) f32, \(PositionRecorder.cardSlots) u16 (sac × \(catalog.count) + carte, 65535 = vide)")
    print("victoires siège 0/1 : \(wins[0]) / \(wins[1])")
}

struct ArenaTally: Sendable {
    var games = 0
    var score = 0.0
    var quadruples: [Double] = []
    var byPair: [Int: (games: Int, score: Double)] = [:]
    var firstGames = 0
    var firstScore = 0.0
    var turns = 0

    mutating func merge(_ other: ArenaTally) {
        games += other.games
        score += other.score
        quadruples += other.quadruples
        firstGames += other.firstGames
        firstScore += other.firstScore
        turns += other.turns
        for (key, value) in other.byPair {
            let current = byPair[key] ?? (0, 0)
            byPair[key] = (current.games + value.games, current.score + value.score)
        }
    }
}

func arena(_ arguments: Arguments, catalog: CardCatalog) async {
    guard let pairsFile = arguments.pairsFile else { fail(usage) }
    var cache: [String: DeckList] = [:]
    let pairs: [(DeckList, DeckList)] = lines(pairsFile).map { line in
        let parts = line.split(separator: "\t").map(String.init)
        guard parts.count == 2 else { fail("ligne de paire invalide : \(line)") }
        let decks = parts.map { path in
            if let known = cache[path] { return known }
            let deck = loadDeck(path, catalog: catalog)
            cache[path] = deck
            return deck
        }
        return (decks[0], decks[1])
    }
    let policyA = Policy(depth: arguments.depth, tweaks: arguments.tweaks.first ?? .standard)
    let policyB = Policy(depth: arguments.depthB ?? arguments.depth, tweaks: arguments.tweaksB)
    let quadruples = max(1, arguments.games / 4)
    let workers = arguments.workers
    let seed = arguments.seed
    let clock = Date()
    let chunk = max(1, quadruples / (workers * 4))
    let total = await withTaskGroup(of: ArenaTally.self) { group in
        var start = 0
        while start < quadruples {
            let range = start..<min(quadruples, start + chunk)
            group.addTask {
                let local = catalog.isolatedCopy()
                var tally = ArenaTally()
                for quad in range {
                    let pairIndex = quad % pairs.count
                    let (x, y) = pairs[pairIndex]
                    let mirror = x.name == y.name && x.main == y.main && x.legends == y.legends
                    let plan: [(index: Int, decks: [DeckList])] = mirror
                        ? [(4 * quad, [x, x]), (4 * quad + 1, [x, x]), (4 * quad + 2, [x, x]), (4 * quad + 3, [x, x])]
                        : [(2 * quad, [x, y]), (2 * quad, [y, x]), (2 * quad + 1, [x, y]), (2 * quad + 1, [y, x])]
                    var quadScore = 0.0
                    for game in plan {
                        let summary = Simulator.playOne(catalog: local, decks: game.decks, index: game.index, seed: seed, policy: policyA, policyB: policyB).summary
                        let score = summary.winner == 0 ? 1.0 : summary.winner == 1 ? 0.0 : 0.5
                        quadScore += score
                        tally.games += 1
                        tally.score += score
                        tally.turns += summary.turns
                        if summary.firstPlayer == 0 {
                            tally.firstGames += 1
                            tally.firstScore += score
                        }
                        let current = tally.byPair[pairIndex] ?? (0, 0)
                        tally.byPair[pairIndex] = (current.games + 1, current.score + score)
                    }
                    tally.quadruples.append(quadScore / 4)
                    await Task.yield()
                }
                return tally
            }
            start += chunk
        }
        var total = ArenaTally()
        for await part in group { total.merge(part) }
        return total
    }
    let mean = total.score / Double(total.games)
    let quadMean = total.quadruples.reduce(0, +) / Double(total.quadruples.count)
    let variance = total.quadruples.reduce(0) { $0 + ($1 - quadMean) * ($1 - quadMean) } / Double(max(1, total.quadruples.count - 1))
    let pairedError = (variance / Double(total.quadruples.count)).squareRoot()
    let binomialError = (mean * (1 - mean) / Double(total.games)).squareRoot()
    if arguments.perPair {
        for index in pairs.indices {
            guard let entry = total.byPair[index] else { continue }
            print(String(format: "  %@ vs %@ : %.1f%% (%d)", pairs[index].0.name, pairs[index].1.name, 100 * entry.score / Double(entry.games), entry.games))
        }
    }
    let secondScore = total.score - total.firstScore
    let secondGames = total.games - total.firstGames
    print(String(format: "A=%@ B=%@ profondeur %@ : score A %.2f%% ± %.2f (erreur type appariée ; binomiale %.2f) sur %d parties, %d paires ; A 1er %.1f%%, A 2e %.1f%% ; %.1f tours par partie ; %.0f s",
                 policyA.tweaks.label, policyB.tweaks.label, policyA.depth == policyB.depth ? "\(policyA.depth)" : "\(policyA.depth)/\(policyB.depth)", 100 * mean, 100 * pairedError, 100 * binomialError, total.games, pairs.count,
                 100 * total.firstScore / Double(max(1, total.firstGames)), 100 * secondScore / Double(max(1, secondGames)), Double(total.turns) / Double(total.games), Date().timeIntervalSince(clock)))
}

func check(_ arguments: Arguments, catalog: CardCatalog) {
    guard let input = arguments.output, let data = FileManager.default.contents(atPath: input) else { fail("check --out positions.bin") }
    guard PositionRecorder.networkLoaded else { fail("aucun modèle chargé") }
    let size = PositionRecorder.rowSize
    let rows = min(arguments.games, data.count / size)
    for row in 0..<rows {
        let base = row * size
        let game = data[base..<base + 4].withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }
        let dense = (0..<PositionRecorder.denseCount).map { index in
            data[(base + 16 + index * 4)..<(base + 20 + index * 4)].withUnsafeBytes { $0.loadUnaligned(as: Float.self) }
        }
        let cardBase = base + 16 + PositionRecorder.denseCount * 4
        let cards = (0..<PositionRecorder.cardSlots).map { index in
            data[(cardBase + index * 2)..<(cardBase + index * 2 + 2)].withUnsafeBytes { $0.loadUnaligned(as: UInt16.self) }
        }
        let probability = PositionRecorder.predict(dense: dense, cards: cards, catalogSize: catalog.count) ?? -1
        print("\(row)\t\(game)\t\(probability)")
    }
}

func site(_ arguments: Arguments, catalog: CardCatalog) {
    guard let input = arguments.decksFile, let output = arguments.output else { fail("site --decks entrees.jsonl --out positions.bin") }
    var table: [String: Int] = [:]
    var rows = Data()
    var count = 0
    for line in lines(input) {
        guard let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
              let match = object["match"] as? String, let label = object["label"] as? Double,
              let request = object["request"], let data = try? JSONSerialization.data(withJSONObject: request) else { continue }
        let index = table[match] ?? table.count
        table[match] = index
        guard let row = SitePositionRecorder.row(request: data, game: index, label: Float(label), catalog: catalog) else { continue }
        rows.append(row.data)
        count += 1
        print("\(index)\t\(label)\t\(row.predicted ?? -1)\t\(row.heuristic)")
    }
    FileManager.default.createFile(atPath: output, contents: rows)
    FileHandle.standardError.write(Data("\(count) positions, \(table.count) parties\n".utf8))
}

let arguments = parse(Array(CommandLine.arguments.dropFirst()))
let catalog: CardCatalog
do { catalog = try CardCatalog.embedded() } catch { fail("base de cartes illisible : \(error)") }
switch arguments.mode {
case "record": await record(arguments, catalog: catalog)
case "arena": await arena(arguments, catalog: catalog)
case "check": check(arguments, catalog: catalog)
case "site": site(arguments, catalog: catalog)
case "bench":
    guard let decksFile = arguments.decksFile else { fail(usage) }
    let decks = lines(decksFile).map { loadDeck($0, catalog: catalog) }
    let result = PositionRecorder.benchmark(catalog: catalog, decks: decks, games: arguments.games, repeats: 200)
    print(String(format: "evaluate : manuelle %.0f ns, apprise %.0f ns par appel (%d appels)", result.heuristic, result.learned, result.calls))
case "keys": print(catalog.data.map(\.key).joined(separator: "\n"))
default: fail(usage)
}
