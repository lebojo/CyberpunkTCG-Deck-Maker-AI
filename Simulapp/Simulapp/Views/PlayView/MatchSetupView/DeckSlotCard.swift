import SimCore
import SwiftUI

struct DeckSlotCard: View {
    @Environment(DeckLibrary.self) private var library

    @Binding var selection: DeckChoice

    let role: String
    let symbol: String

    private var entry: DeckEntry? {
        guard case .deck(let id) = selection else { return nil }
        return library.entry(id)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(role, systemImage: symbol)
                .font(.zoneTitle)
                .foregroundStyle(.tint)
            DeckMenuPicker(selection: $selection)
            if let entry {
                HStack(spacing: 8) {
                    ForEach(Array(entry.deck.legends.enumerated()), id: \.offset) { _, id in
                        CardTile(cardId: id, width: 78)
                    }
                }
                HStack {
                    DeckColorDots(deck: entry.deck)
                    Text("\(entry.deck.main.count) cartes · \(entry.group)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { _ in CardBack().frame(width: 78) }
                }
                .overlay {
                    if selection == .random {
                        Image(systemName: "dice.fill")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.tint)
                            .padding(10)
                            .background(.regularMaterial, in: .circle)
                    }
                }
                Text(selection == .random ? "Tiré au hasard à chaque partie" : "Choisissez un deck")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .panel()
    }
}

struct DeckMenuPicker: View {
    @Environment(DeckLibrary.self) private var library

    @Binding var selection: DeckChoice

    var body: some View {
        Picker("Deck", selection: $selection) {
            Text("Choisir un deck…").tag(DeckChoice.unselected)
            Label("Deck aléatoire", systemImage: "dice.fill").tag(DeckChoice.random)
            ForEach(library.groups, id: \.self) { group in
                Section(group) {
                    ForEach(library.entries(in: group).filter(\.isValid)) { entry in
                        Text(entry.name).tag(DeckChoice.deck(entry.id))
                    }
                }
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .fixedSize()
    }
}
