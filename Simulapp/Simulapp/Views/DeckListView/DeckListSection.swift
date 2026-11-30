import SwiftUI

struct DeckListSection: View {
    @Environment(DeckLibrary.self) private var library
    @State private var pendingDeletion: DeckEntry?

    let group: String
    let query: String

    private var entries: [DeckEntry] {
        let all = library.entries(in: group)
        return query.isEmpty ? all : all.filter { $0.name.localizedStandardContains(query) }
    }

    var body: some View {
        let entries = entries
        if !entries.isEmpty {
            Section("\(group) · \(entries.count)") {
                ForEach(entries) { entry in
                    NavigationLink(value: entry.draft) {
                        DeckListRow(entry: entry)
                    }
                    .swipeActions(allowsFullSwipe: false) {
                        Button("Supprimer", systemImage: "trash", role: .destructive) { pendingDeletion = entry }
                        Button("Dupliquer", systemImage: "plus.square.on.square") { library.duplicate(entry.id) }
                    }
                    .contextMenu {
                        DeckActionsMenu(entry: entry, pendingDeletion: $pendingDeletion)
                    }
                }
            }
            .confirmationDialog("Supprimer ce deck ?", isPresented: $pendingDeletion.isPresented, titleVisibility: .visible, presenting: pendingDeletion) { entry in
                Button("Supprimer « \(entry.name) »", role: .destructive) { library.delete([entry.id]) }
            } message: { entry in
                Text(entry.draft.bundle == nil ? "Cette action est définitive." : "Ce deck fourni pourra revenir avec « Restaurer les decks fournis ».")
            }
        }
    }
}

struct DeckListRow: View {
    let entry: DeckEntry

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if entry.isFinal { Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption) }
                    Text(entry.name).font(.body.weight(.semibold)).lineLimit(1)
                }
                Text(entry.isValid ? "\(entry.draft.mainCount) cartes · \(entry.draft.source.title)" : entry.problems)
                    .font(.caption)
                    .foregroundStyle(entry.isValid ? Color.secondary : Color.red)
                    .lineLimit(2)
            }
            Spacer()
            DeckColorDots(deck: entry.deck)
        }
    }
}

struct DeckActionsMenu: View {
    @Environment(DeckLibrary.self) private var library
    @Binding var pendingDeletion: DeckEntry?

    let entry: DeckEntry

    init(entry: DeckEntry, pendingDeletion: Binding<DeckEntry?>) {
        self.entry = entry
        _pendingDeletion = pendingDeletion
    }

    var body: some View {
        ShareLink(item: library.file(for: entry.draft), preview: SharePreview(entry.name)) {
            Label("Exporter", systemImage: "square.and.arrow.up")
        }
        Button("Dupliquer", systemImage: "plus.square.on.square") { library.duplicate(entry.id) }
        Divider()
        Button("Supprimer", systemImage: "trash", role: .destructive) { pendingDeletion = entry }
    }
}
