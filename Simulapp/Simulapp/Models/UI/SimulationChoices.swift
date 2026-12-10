enum RunMode: String, CaseIterable, Identifiable {
    case standard
    case gauntlet
    case tournament
    case trace
    case improve

    var id: Self { self }

    var symbol: String {
        switch self {
        case .standard: "square.grid.3x3.fill"
        case .gauntlet: "target"
        case .tournament: "trophy.fill"
        case .trace: "list.bullet.rectangle"
        case .improve: "stethoscope"
        }
    }

    var title: String {
        switch self {
        case .standard: "Duel · Matrice"
        case .gauntlet: "Gauntlet"
        case .tournament: "Tournois"
        case .trace: "Trace"
        case .improve: "Améliorer"
        }
    }
}
