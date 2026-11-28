import SimCore
import SwiftUI

struct CardInspectorView: View {
    @Environment(CardLibrary.self) private var cards
    @Environment(CardSelection.self) private var selection

    var body: some View {
        if let id = selection.cardId {
            CardDetailView(cardId: id, card: cards.data(id), isImplemented: cards.catalog.isDedicated(id))
                .id(id)
        } else {
            ContentUnavailableView("Aucune carte", systemImage: "rectangle.portrait.on.rectangle.portrait", description: Text("Touchez une carte pour l'afficher ici."))
        }
    }
}

struct CardDetailView: View {
    let cardId: Int
    let card: CardData
    let isImplemented: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                CardArtwork(cardId: cardId)
                    .frame(maxWidth: 300)
                    .shadow(color: Color.card(card.color).opacity(0.45), radius: 18, y: 8)
                    .frame(maxWidth: .infinity)
                CardActionsSection(cardId: cardId)
                CardHeader(card: card)
                CardStatsRow(card: card)
                CardRulesBox(text: card.rulesText, color: card.color)
                CardTagsRow(card: card, isImplemented: isImplemented)
            }
            .padding()
        }
    }
}

struct CardHeader: View {
    let card: CardData

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.name).font(.cardTitle)
            if let subname = card.subname {
                Text(subname).font(.headline).foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Label(card.kind.rawValue, systemImage: card.kind.symbol)
                Text("·")
                Text(card.color?.frenchName ?? "Sans couleur")
                    .foregroundStyle(Color.card(card.color))
            }
            .font(.subheadline.weight(.semibold))
        }
    }
}

struct CardStatsRow: View {
    let card: CardData

    var body: some View {
        HStack(spacing: 10) {
            CardStatBox(title: "Coût", value: card.cost.map(String.init) ?? "–", symbol: "eurosign.circle.fill")
            CardStatBox(title: "Puissance", value: String(card.power), symbol: "bolt.fill")
            CardStatBox(title: "RAM", value: card.ram.map(String.init) ?? "–", symbol: "memorychip.fill")
        }
    }
}

struct CardStatBox: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).foregroundStyle(.tint)
            Text(value).font(.statNumber)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.background.secondary, in: .rect(cornerRadius: 14))
    }
}

struct CardRulesBox: View {
    let text: String
    let color: CardColor?

    var body: some View {
        Text(text.isEmpty ? "Aucun texte." : text)
            .textSelection(.enabled)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card(color).opacity(0.1), in: .rect(cornerRadius: 14))
            .overlay(alignment: .leading) {
                UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14)
                    .fill(Color.card(color))
                    .frame(width: 4)
            }
    }
}

struct CardTagsRow: View {
    let card: CardData
    let isImplemented: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !card.tags.isEmpty {
                Text(card.tags.map(\.rawValue.capitalized).sorted().joined(separator: " · "))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack {
                StatPill(symbol: card.isSellable ? "eurosign.arrow.circlepath" : "nosign", text: card.isSellable ? "Vendable" : "Non vendable")
                StatPill(symbol: isImplemented ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                         text: isImplemented ? "Effet codé" : "Mots-clés seuls",
                         tint: isImplemented ? .cardGreen : .orange)
            }
        }
    }
}
