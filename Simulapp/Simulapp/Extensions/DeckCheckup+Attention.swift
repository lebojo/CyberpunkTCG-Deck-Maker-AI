import SimCore

extension DeckCheckup.Card {
    static let attentionRate = 0.3

    var isOftenSold: Bool { (soldRate ?? 0) >= Self.attentionRate }
    var isOftenStuck: Bool { (stuckRate ?? 0) >= Self.attentionRate }
    var hasNegativeDelta: Bool { (delta ?? 0) < 0 }
    var needsAttention: Bool { isOftenSold || isOftenStuck || hasNegativeDelta }
}
