import SwiftUI

struct RootView: View {
    @Environment(CardSelection.self) private var selection
    @State private var screen: AppScreen = .simulator

    var body: some View {
        @Bindable var selection = selection
        AppTabView(screen: $screen)
            .inspector(isPresented: $selection.isInspectorPresented) {
                CardInspectorView()
                    .inspectorColumnWidth(min: 280, ideal: 340, max: 440)
            }
    }
}
