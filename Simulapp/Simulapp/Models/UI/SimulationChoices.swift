import SimCore
import SimRunner

enum RunMode: String, CaseIterable, Identifiable {
    case standard
    case gauntlet
    case tournament
    case trace

    var id: Self { self }

    var symbol: String {
        switch self {
        case .standard: "square.grid.3x3.fill"
        case .gauntlet: "target"
        case .tournament: "trophy.fill"
        case .trace: "list.bullet.rectangle"
        }
    }

    var title: String {
        switch self {
        case .standard: "Duel · Matrice"
        case .gauntlet: "Gauntlet"
        case .tournament: "Tournois"
        case .trace: "Trace"
        }
    }
}

enum SecondSeatChoice: String, CaseIterable, Identifiable {
    case same
    case search
    case mcts
    case greedy

    var id: Self { self }

    var seat: SeatAI? {
        switch self {
        case .same: nil
        case .search: .search
        case .mcts: .mcts
        case .greedy: .greedy
        }
    }

    var title: String {
        switch self {
        case .same: "Même IA"
        case .search: "Recherche"
        case .mcts: "MCTS"
        case .greedy: "Gloutonne"
        }
    }
}

enum BlockLookaheadChoice: String, CaseIterable, Identifiable {
    case automatic
    case on
    case off

    var id: Self { self }

    var value: Bool? {
        switch self {
        case .automatic: nil
        case .on: true
        case .off: false
        }
    }

    var title: String {
        switch self {
        case .automatic: "Défaut (on avec MCTS)"
        case .on: "On"
        case .off: "Off"
        }
    }
}

extension MainAI {
    var title: String {
        switch self {
        case .search: "Recherche"
        case .greedy: "Gloutonne"
        case .versus: "Versus"
        case .mcts: "MCTS"
        }
    }
}

extension SeatAI {
    var title: String {
        switch self {
        case .greedy: "Gloutonne"
        case .search: "Recherche"
        case .mcts: "MCTS"
        }
    }
}

extension OldSeats {
    var title: String {
        switch self {
        case .none: "Aucune"
        case .second: "2e deck (b)"
        case .both: "Les deux (all)"
        }
    }
}
