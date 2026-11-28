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
      --ai search|greedy|versus|mcts : IA qui explore ses coups (défaut), heuristique rapide, 1er deck en recherche contre 2e en heuristique, ou Monte-Carlo (MCTS + blocages anticipés)
      --iterations N : itérations MCTS par décision (défaut \(SearchConfig.defaultIterations)) ; --worlds N : mondes déterminisés par décision (\(SearchConfig.defaultWorlds)) ; --exploration X : constante UCB (\(SearchConfig.defaultExploration))
      --block-lookahead on|off : blocages décidés par simulation (défaut : on avec mcts, off sinon) ; --block-samples N --block-depth N (\(SearchConfig.defaultBlockSamples), \(SearchConfig.defaultBlockDepth))
      --ai-b search|mcts|greedy : outil de dev, IA du 2e siège (réglages par défaut de cette IA, sans --block-lookahead)
      --ai-swap : outil de dev, en duel, joue aussi le duel decks échangés (mêmes IA par siège) et donne le win rate de l'IA du 1er siège
      --samples N --depth N --shortlist N : mains adverses tirées par décision, tours projetés, coups approfondis (3, 3, 4)
      --md fichier.md : écrit aussi le tableau de résultats au format Markdown
      --trace  : affiche le déroulé d'une seule partie
      --card-stats : stats par carte (piochée, jouée, bloquée en main, win rate associé) pour chaque deck, en duel, matrice ou gauntlet
      --gauntlet : le 1er deck affronte chacun des autres, sans les duels des autres entre eux
      --coverage : liste les cartes qui ont un effet codé et celles qui restent à coder (aucun deck nécessaire)
      --no-live : désactive l'affichage en direct
      --bluff on|off : active ou non le bluff de l'IA (finir son tour en gardant du mana et des Units prêtes)
      --opponent-budget N : décisions cherchées par tour adverse simulé dans la recherche (0 = adversaire glouton, défaut 1)
      --ai-old b|all : outil de dev, l'ancienne IA (avant bluff, défense et adversaire simulé) joue le 2e deck (b) ou les deux (all)
      --bluff-ab : outil de dev, bluff activé pour le 1er deck seulement (test A/B, sans --bluff ni --ai-old all ni --ai greedy)
      En tournoi, --ai versus / --ai-old b / --bluff-ab : le 1er deck a l'IA du 1er siège, tous les autres celle du 2e. Interdits en matrice.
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
            case "--ai":
                guard let value = iterator.next(), ["search", "greedy", "versus", "mcts"].contains(value) else { throw OptionError.usage("--ai attend search, greedy, versus ou mcts") }
                options.search = value != "greedy"
                options.versus = value == "versus"
                options.mcts = value == "mcts"
            case "--ai-b":
                guard let value = iterator.next(), let seat = SeatAI(rawValue: value) else { throw OptionError.usage("--ai-b attend search, mcts ou greedy") }
                options.secondSeat = seat
            case "--ai-swap": options.swapSeats = true
            case "--iterations": options.iterations = try positive(iterator.next(), "--iterations")
            case "--worlds": options.worlds = try positive(iterator.next(), "--worlds")
            case "--exploration":
                guard let value = iterator.next(), let number = Double(value), number >= 0 else { throw OptionError.usage("--exploration attend un nombre positif ou nul") }
                options.exploration = number
            case "--block-lookahead":
                guard let value = iterator.next(), ["on", "off"].contains(value) else { throw OptionError.usage("--block-lookahead attend on ou off") }
                options.blockLookahead = value == "on"
            case "--block-samples": options.blockSamples = try positive(iterator.next(), "--block-samples")
            case "--block-depth":
                guard let value = iterator.next(), let depth = Int(value), depth >= 0 else { throw OptionError.usage("--block-depth attend un entier positif ou nul") }
                options.blockDepth = depth
            case "--md":
                guard let value = iterator.next() else { throw OptionError.usage("--md attend un chemin de fichier .md") }
                options.markdownPath = NSString(string: value).expandingTildeInPath
            case "--samples": options.samples = try positive(iterator.next(), "--samples")
            case "--depth": options.depth = try positive(iterator.next(), "--depth")
            case "--shortlist": options.shortlist = try positive(iterator.next(), "--shortlist")
            case "--trace": options.trace = true
            case "--coverage": options.coverage = true
            case "--card-stats": options.cardStats = true
            case "--gauntlet": options.gauntlet = true
            case "--no-live": options.live = false
            case "--bluff":
                guard let value = iterator.next(), ["on", "off"].contains(value) else { throw OptionError.usage("--bluff attend on ou off") }
                options.bluff = value == "on"
                options.bluffExplicit = true
            case "--opponent-budget":
                guard let value = iterator.next(), let budget = Int(value), budget >= 0 else { throw OptionError.usage("--opponent-budget attend un entier positif ou nul") }
                options.opponentBudget = budget
            case "--ai-old":
                guard let value = iterator.next(), ["b", "all"].contains(value) else { throw OptionError.usage("--ai-old attend b ou all") }
                options.oldSeats = value == "b" ? .second : .both
            case "--bluff-ab": options.bluffSeats = .firstOnly
            case "--cards":
                throw OptionError.usage("--cards n'existe plus : la base de cartes est embarquée (lancer FetchCards pour la mettre à jour)")
            default:
                options.deckPaths.append(argument)
            }
        }
        guard options.coverage || options.deckPaths.count >= 2 else { throw OptionError.usage(usage) }
        try validateCombinations(options, deckCount: options.deckPaths.count)
        return options
    }

    public static func validateCombinations(_ options: SimulationOptions, deckCount: Int) throws {
        let bluffWanted = options.bluffSeats == .firstOnly || (options.bluffExplicit && options.bluff)
        if options.bluffSeats == .firstOnly && options.bluffExplicit {
            throw OptionError.usage("--bluff-ab règle déjà le bluff (1er deck seulement) : ne pas le combiner avec --bluff")
        }
        if bluffWanted && options.oldSeats == .both {
            throw OptionError.usage("--ai-old all désactive le bluff des deux decks : incompatible avec --bluff on et --bluff-ab")
        }
        if bluffWanted && !options.search {
            throw OptionError.usage("le bluff n'existe qu'en mode recherche : incompatible avec --ai greedy")
        }
        if options.cardStats && (options.tournaments > 0 || options.trace) {
            throw OptionError.usage("--card-stats fonctionne en duel, matrice ou gauntlet : incompatible avec --tournaments et --trace")
        }
        if options.gauntlet && (options.tournaments > 0 || options.trace) {
            throw OptionError.usage("--gauntlet est incompatible avec --tournaments et --trace")
        }
        if options.blockLookahead == true && !options.search {
            throw OptionError.usage("--block-lookahead on n'existe qu'en recherche : incompatible avec --ai greedy")
        }
        if options.secondSeat != nil && (options.versus || options.oldSeats != .none || options.bluffSeats == .firstOnly) {
            throw OptionError.usage("--ai-b règle déjà le 2e siège : incompatible avec --ai versus, --ai-old et --bluff-ab")
        }
        if options.swapSeats && (deckCount != 2 || options.tournaments > 0 || options.trace || options.gauntlet) {
            throw OptionError.usage("--ai-swap ne fonctionne qu'en duel (2 decks, sans --tournaments, --trace ni --gauntlet)")
        }
        let matrix = deckCount >= 3 && options.tournaments == 0 && !options.trace && !options.gauntlet
        let seats = options.seatPolicies
        if matrix && seats[0] != seats[1] {
            throw OptionError.usage("en matrice (3 decks ou plus), les deux sièges doivent avoir la même IA : --ai versus, --ai-old b, --ai-b et --bluff-ab ne sont possibles qu'en duel ou en tournoi")
        }
    }

    static func positive(_ value: String?, _ name: String) throws -> Int {
        guard let value, let number = Int(value), number > 0 else { throw OptionError.usage("\(name) attend un entier positif") }
        return number
    }
}
