import Foundation
import SimCore

public enum OptionError: Error, CustomStringConvertible, Equatable {
    case usage(String)

    public var description: String {
        switch self {
        case .usage(let message): return message
        }
    }
}

public enum OptionParser {
    public static let usage = """
    Usage : DeckSim <deck1.txt> <deck2.txt> [deck3.txt ...] [--games N] [--seed S] [--workers N] [--trace]
      2 decks  : duel détaillé
      3+ decks : matrice de tous les duels + classement
      --tournaments N [--bo 3] : N tournois à élimination directe, ordre de départ aléatoire, classés par titres gagnés
      --depth N : nombre de tours que l'IA anticipe (défaut \(SearchConfig.defaultDepth), de \(SearchConfig.depthRange.lowerBound) à \(SearchConfig.depthRange.upperBound))
      --md fichier.md : écrit aussi le tableau de résultats au format Markdown
      --trace  : affiche le déroulé d'une seule partie
      --card-stats : stats par carte (piochée, jouée, bloquée en main, win rate associé) pour chaque deck, en duel, matrice ou gauntlet
      --gauntlet : le 1er deck affronte chacun des autres, sans les duels des autres entre eux
      --json fichier.json : avec --improve, écrit aussi le bilan au format JSON
      --improve : bilan du 1er deck contre tous les autres (forces et faiblesses par couleurs, cartes, Légendes, combos) ; 20 parties par adversaire si --games n'est pas donné. Champ conseillé : Optimization/tools/improve.sh deck.txt
      --coverage : liste les cartes qui ont un effet codé et celles qui restent à coder (aucun deck nécessaire)
      --no-live : désactive l'affichage en direct
      --reference-b : le 2e deck (en duel) ou chaque adversaire (en gauntlet) joue avec l'IA de référence (sans les améliorations), le 1er avec l'IA standard, même profondeur
      --tweaks-a L / --tweaks-b L : améliorations de l'IA du côté A (1er deck) ou B (les autres) : none, standard ou une liste séparée par des virgules (\(AITweaks.named.map(\.name).joined(separator: ", ")))
    """

    public static func parse(_ arguments: [String]) throws -> SimulationOptions {
        var options = SimulationOptions()
        var iterator = arguments.makeIterator()
        while let argument = iterator.next() {
            switch argument {
            case "--games": options.games = try positive(iterator.next(), "--games")
            case "--seed":
                guard let value = iterator.next(), let seed = UInt64(value) else { throw OptionError.usage("--seed attend un entier") }
                options.seed = seed
            case "--workers": options.workers = try positive(iterator.next(), "--workers")
            case "--tournaments": options.tournaments = try positive(iterator.next(), "--tournaments")
            case "--bo":
                guard let value = iterator.next(), let bestOf = Int(value), bestOf > 0, bestOf % 2 == 1 else { throw OptionError.usage("--bo attend un entier impair (1, 3, 5)") }
                options.bestOf = bestOf
            case "--json":
                guard let value = iterator.next() else { throw OptionError.usage("--json attend un chemin de fichier .json") }
                options.jsonPath = NSString(string: value).expandingTildeInPath
            case "--md":
                guard let value = iterator.next() else { throw OptionError.usage("--md attend un chemin de fichier .md") }
                options.markdownPath = NSString(string: value).expandingTildeInPath
            case "--depth":
                guard let value = iterator.next(), let depth = Int(value), SearchConfig.depthRange.contains(depth) else {
                    throw OptionError.usage("--depth attend un entier de \(SearchConfig.depthRange.lowerBound) à \(SearchConfig.depthRange.upperBound)")
                }
                options.depth = depth
            case "--trace": options.trace = true
            case "--coverage": options.coverage = true
            case "--card-stats": options.cardStats = true
            case "--gauntlet": options.gauntlet = true
            case "--improve": options.improve = true
            case "--no-live": options.live = false
            case "--reference-b": options.tweaksB = .none
            case "--tweaks-a": options.tweaksA = try tweaks(iterator.next(), "--tweaks-a")
            case "--tweaks-b": options.tweaksB = try tweaks(iterator.next(), "--tweaks-b")
            case "--ai", "--ai-b", "--ai-swap", "--ai-old", "--bluff", "--bluff-ab", "--samples", "--shortlist", "--opponent-budget",
                 "--iterations", "--worlds", "--exploration", "--block-lookahead", "--block-samples", "--block-depth":
                throw OptionError.usage("\(argument) n'existe plus : une seule IA (recherche avec blocages anticipés et bluff), réglable seulement avec --depth N")
            case "--cards":
                throw OptionError.usage("--cards n'existe plus : la base de cartes est embarquée (lancer FetchCards pour la mettre à jour)")
            default:
                options.deckPaths.append(argument)
            }
        }
        guard options.coverage || options.deckPaths.count >= 2 else { throw OptionError.usage(usage) }
        if options.improve && !arguments.contains("--games") { options.games = SimulationOptions.improveGames }
        try validateCombinations(options, deckCount: options.deckPaths.count)
        return options
    }

    public static func validateCombinations(_ options: SimulationOptions, deckCount: Int) throws {
        if options.cardStats && (options.tournaments > 0 || options.trace) {
            throw OptionError.usage("--card-stats fonctionne en duel, matrice ou gauntlet : incompatible avec --tournaments et --trace")
        }
        if !options.isSymmetric && (options.tournaments > 0 || (deckCount > 2 && !options.gauntlet)) {
            throw OptionError.usage("deux IA différentes (--reference-b, --tweaks-a, --tweaks-b) : seulement en duel, gauntlet ou --trace")
        }
        if options.improve && (options.tournaments > 0 || options.trace || options.gauntlet) {
            throw OptionError.usage("--improve est incompatible avec --tournaments, --trace et --gauntlet")
        }
        if options.gauntlet && (options.tournaments > 0 || options.trace) {
            throw OptionError.usage("--gauntlet est incompatible avec --tournaments et --trace")
        }
    }

    static func tweaks(_ value: String?, _ name: String) throws -> AITweaks {
        guard let value, let parsed = AITweaks.parse(value) else {
            throw OptionError.usage("\(name) attend all, none, standard ou une liste parmi : \(AITweaks.named.map(\.name).joined(separator: ", "))")
        }
        return parsed
    }

    static func positive(_ value: String?, _ name: String) throws -> Int {
        guard let value, let number = Int(value), number > 0 else { throw OptionError.usage("\(name) attend un entier positif") }
        return number
    }
}
