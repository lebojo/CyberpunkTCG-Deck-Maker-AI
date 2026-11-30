import SwiftUI

struct InspectorToolbarItem: ToolbarContent {
    @Environment(CardSelection.self) private var selection

    var body: some ToolbarContent {
        ToolbarItem {
            Button("Inspecteur", systemImage: "sidebar.trailing") {
                selection.isInspectorPresented.toggle()
            }
        }
    }
}
