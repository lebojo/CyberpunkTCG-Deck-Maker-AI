import SimCore
import SwiftUI

struct ActionBar: View {
    @Environment(MatchModel.self) private var match

    var body: some View {
        let actions = match.availableActions
        HStack(spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(match.sortedCategories, id: \.self) { category in
                        ActionCategoryMenu(category: category, actions: actions.filter { $0.category == category })
                    }
                }
            }
            .scrollIndicators(.hidden)
            if let end = actions.first(where: \.endsTurn) {
                Button {
                    match.choose(end)
                } label: {
                    Label("Finir le tour", systemImage: "checkmark.circle.fill").font(.headline)
                }
                .buttonStyle(.borderedProminent)
            } else if match.isWaitingForAI {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("L'IA réfléchit…").font(.pill)
                }
            }
        }
        .controlSize(.regular)
        .fixedSize(horizontal: false, vertical: true)
        .opacity(match.snapshot?.isOver == true ? 0 : 1)
    }
}

struct ActionCategoryMenu: View {
    @Environment(MatchModel.self) private var match

    let category: PlayerAction.Category
    let actions: [PlayerAction]

    var body: some View {
        Menu {
            ForEach(actions) { action in
                Button(action.title) { match.choose(action) }
            }
        } label: {
            Label(actions.isEmpty ? category.title : "\(category.title) \(actions.count)", systemImage: category.symbol)
                .font(.subheadline.weight(.semibold))
        }
        .menuStyle(.button)
        .buttonStyle(.bordered)
        .tint(.primary)
        .disabled(actions.isEmpty)
        .opacity(actions.isEmpty ? 0.45 : 1)
        .fixedSize()
    }
}
