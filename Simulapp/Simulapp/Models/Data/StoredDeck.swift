import Foundation
import SwiftData

@Model
final class StoredDeck {
    @Attribute(.unique) var identifier: String
    var name: String
    var group: String
    var source: String
    var legends: [String]
    var main: [DeckCardLine]
    var bundleChecksum: String?
    var isEdited: Bool = false
    var isRemoved: Bool = false
    var updatedAt: Date

    init(_ draft: DeckDraft) {
        identifier = draft.id
        name = draft.name
        group = draft.group
        source = draft.source.text
        legends = draft.legends
        main = draft.main
        bundleChecksum = draft.bundle?.checksum
        isEdited = draft.bundle?.isEdited ?? false
        isRemoved = false
        updatedAt = .now
    }

    var draft: DeckDraft {
        DeckDraft(id: identifier, name: name, group: group, source: DeckSource(text: source), legends: legends, main: main,
                  bundle: bundleChecksum.map { BundleStamp(checksum: $0, isEdited: isEdited) })
    }

    var bundledState: BundledDeckState? {
        bundleChecksum.map { BundledDeckState(checksum: $0, isEdited: isEdited, isRemoved: isRemoved) }
    }

    func update(from draft: DeckDraft) {
        name = draft.name
        group = draft.group
        source = draft.source.text
        legends = draft.legends
        main = draft.main
        bundleChecksum = draft.bundle?.checksum
        isEdited = draft.bundle?.isEdited ?? false
        isRemoved = false
        updatedAt = .now
    }
}
