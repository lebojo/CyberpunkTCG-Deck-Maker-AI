import SimCore
import SwiftUI

struct CardActionsSection: View {
    @Environment(MatchModel.self) private var match
    @Environment(CardSelection.self) private var selection

    let cardId: Int

    var body: some View {
        let actions = selection.actionCategories.isEmpty ? [] : match.actions(for: cardId, in: selection.actionCategories)
        let reactions = match.reactions(for: cardId)
        if !actions.isEmpty || !reactions.isEmpty {
            VStack(spacing: 8) {
                ForEach(actions) { action in
                    InspectorActionButton(title: action.title, symbol: action.category.symbol) {
                        match.choose(action)
                    }
                }
                ForEach(reactions) { option in
                    InspectorActionButton(title: option.title, symbol: option.category.symbol) {
                        match.answer(.reaction(option))
                    }
                }
            }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
}

struct InspectorActionButton: View {
    @Environment(CardSelection.self) private var selection

    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button {
            action()
            closeOnCompactScreens()
        } label: {
            Label(title, systemImage: symbol)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    private func closeOnCompactScreens() {
        #if os(iOS)
        if UIDevice.current.userInterfaceIdiom == .phone { selection.isInspectorPresented = false }
        #endif
    }
}
