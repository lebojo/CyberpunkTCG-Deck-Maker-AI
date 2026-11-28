import SwiftUI

struct RootView: View {
    enum Screen: String, CaseIterable, Identifiable {
        case simulator
        case play
        case cards

        var id: Self { self }

        var title: String {
            switch self {
            case .simulator: "Simulateur"
            case .play: "Jouer contre l'IA"
            case .cards: "Cartes"
            }
        }

        var icon: String {
            switch self {
            case .simulator: "chart.bar.xaxis"
            case .play: "gamecontroller.fill"
            case .cards: "rectangle.stack.fill"
            }
        }
    }

    @Environment(CardSelection.self) private var selection
    @State private var screen: Screen? = .simulator

    var body: some View {
        @Bindable var selection = selection
        NavigationSplitView {
            List(Screen.allCases, selection: $screen) { item in
                Label(item.title, systemImage: item.icon)
            }
            .navigationTitle("Simulapp")
        } detail: {
            NavigationStack {
                ScreenContent(screen: screen ?? .simulator)
                    .toolbar {
                        ToolbarItem {
                            Button("Inspecteur", systemImage: "sidebar.trailing") {
                                selection.isInspectorPresented.toggle()
                            }
                        }
                    }
            }
        }
        .inspector(isPresented: $selection.isInspectorPresented) {
            CardInspectorView()
                .inspectorColumnWidth(min: 280, ideal: 340, max: 440)
        }
    }
}

struct ScreenContent: View {
    let screen: RootView.Screen

    var body: some View {
        switch screen {
        case .simulator: SimulatorView()
        case .play: PlayView()
        case .cards: CardBrowserView()
        }
    }
}
