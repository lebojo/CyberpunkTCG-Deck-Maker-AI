public struct AITweaks: OptionSet, Sendable, Hashable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let fightShortlist = AITweaks(rawValue: 1 << 0)
    public static let heavierBoard = AITweaks(rawValue: 1 << 1)
    public static let turnPlan = AITweaks(rawValue: 1 << 2)
    public static let learnedValue = AITweaks(rawValue: 1 << 8)
    public static let learnedAlternate = AITweaks(rawValue: 1 << 10)
    public static let leafValue = AITweaks(rawValue: 1 << 11)

    public static let none: AITweaks = []
    public static let standard: AITweaks = [.fightShortlist, .learnedValue, .leafValue, .turnPlan]

    public static let named: [(name: String, tweak: AITweaks)] = [
        ("fights", .fightShortlist),
        ("board", .heavierBoard),
        ("plan", .turnPlan),
        ("learned", .learnedValue),
        ("learnedB", .learnedAlternate),
        ("leaf", .leafValue),
    ]

    public static func parse(_ text: String) -> AITweaks? {
        switch text {
        case "none", "reference": return AITweaks.none
        case "standard", "default": return .standard
        default: break
        }
        var result: AITweaks = []
        for part in text.split(separator: ",") {
            guard let entry = named.first(where: { $0.name == part }) else { return nil }
            result.insert(entry.tweak)
        }
        return result
    }

    public var label: String {
        if isEmpty { return "référence" }
        if self == .standard { return "standard" }
        return AITweaks.named.filter { contains($0.tweak) }.map(\.name).joined(separator: ",")
    }
}

extension Game {
    func uses(_ tweak: AITweaks, _ p: Int) -> Bool {
        policies[p].config.tweaks.contains(tweak)
    }
}
