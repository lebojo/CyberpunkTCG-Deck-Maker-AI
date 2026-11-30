import Foundation

nonisolated enum DeckSource: Hashable, Identifiable, Sendable {
    case none
    case meta
    case community
    case recent
    case own
    case final
    case custom(String)

    static let known: [DeckSource] = [.none, .meta, .community, .recent, .own, .final]

    init(text: String?) {
        let value = (text ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        self = Self.known.first { $0.text == value } ?? .custom(value)
    }

    var id: String { text }

    var text: String {
        switch self {
        case .none: ""
        case .meta: "meta"
        case .community: "community"
        case .recent: "recent"
        case .own: "own"
        case .final: "final"
        case .custom(let value): value
        }
    }

    var title: String {
        switch self {
        case .none: "Aucune"
        case .meta: "Meta"
        case .community: "Communauté"
        case .recent: "Récent"
        case .own: "Perso"
        case .final: "Final"
        case .custom(let value): value.capitalized
        }
    }

    var isCustom: Bool {
        if case .custom = self { return true }
        return false
    }

    var isGauntletOpponent: Bool {
        self != .none && self != .final
    }
}
