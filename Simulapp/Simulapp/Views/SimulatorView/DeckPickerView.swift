import SwiftUI

struct DeckPickerView: View {
    @Environment(DeckLibrary.self) private var library
    @State private var query = ""
    @Binding var selection: [DeckEntry.ID]

    var body: some View {
        List {
            ForEach(library.groups, id: \.self) { group in
                DeckGroupSection(group: group, query: query, selection: $selection)
            }
        }
        .searchable(text: $query, prompt: "Nom du deck")
        .navigationTitle("Decks · \(selection.count) choisis")
        .toolbar {
            ToolbarItem {
                Button("Tout sélectionner", systemImage: "checkmark.circle") { selectAllVisible() }
                    .disabled(visibleSelectable.allSatisfy { selection.contains($0.id) })
            }
            ToolbarItem {
                Button("Tout désélectionner", systemImage: "xmark.circle") { selection.removeAll() }
                    .disabled(selection.isEmpty)
            }
        }
    }

    private var visibleSelectable: [DeckEntry] {
        library.entries.filter { $0.isValid && (query.isEmpty || $0.name.localizedStandardContains(query)) }
    }

    private func selectAllVisible() {
        for entry in visibleSelectable where !selection.contains(entry.id) { selection.append(entry.id) }
    }
}

struct DeckGroupSection: View {
    @Environment(DeckLibrary.self) private var library

    let group: String
    let query: String
    @Binding var selection: [DeckEntry.ID]

    private var entries: [DeckEntry] {
        let all = library.entries(in: group)
        return query.isEmpty ? all : all.filter { $0.name.localizedStandardContains(query) }
    }

    var body: some View {
        if !entries.isEmpty {
            Section {
                ForEach(entries) { entry in
                    DeckPickerRow(entry: entry, isSelected: selection.contains(entry.id)) {
                        if let index = selection.firstIndex(of: entry.id) { selection.remove(at: index) } else { selection.append(entry.id) }
                    }
                }
            } header: {
                HStack {
                    Text(group)
                    if entries.contains(where: \.isFinal) {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                    }
                    Spacer()
                    Button("Tout", systemImage: "checkmark.circle") {
                        for entry in entries where entry.isValid && !selection.contains(entry.id) { selection.append(entry.id) }
                    }
                    .labelStyle(.titleAndIcon)
                    .font(.caption)
                    .buttonStyle(.borderless)
                }
            }
        }
    }
}

struct DeckPickerRow: View {
    let entry: DeckEntry
    let isSelected: Bool
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        if entry.isFinal { Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption) }
                        Text(entry.name).lineLimit(1)
                    }
                    if !entry.isValid {
                        Text(entry.problems).font(.caption).foregroundStyle(.red)
                    }
                }
                Spacer()
                DeckColorDots(deck: entry.deck)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!entry.isValid)
    }
}
