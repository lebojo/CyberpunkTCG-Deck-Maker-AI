import SwiftUI

struct AppTabView: View {
    @Binding var screen: AppScreen

    var body: some View {
        TabView(selection: $screen) {
            ForEach(AppScreen.allCases) { item in
                Tab(item.title, systemImage: item.icon, value: item) {
                    NavigationStack {
                        AppScreenContent(screen: item)
                            .toolbar { InspectorToolbarItem() }
                    }
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

struct AppScreenContent: View {
    let screen: AppScreen

    var body: some View {
        switch screen {
        case .simulator: SimulatorView()
        case .play: PlayView()
        case .decks: DeckListView()
        case .cards: CardBrowserView()
        }
    }
}
