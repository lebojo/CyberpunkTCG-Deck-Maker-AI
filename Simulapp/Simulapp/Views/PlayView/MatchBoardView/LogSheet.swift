import SwiftUI

struct LogSheet: View {
    @Environment(MatchModel.self) private var match
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(match.logLines.enumerated().reversed()), id: \.offset) { _, line in
                    Text(line)
                        .font(.logLine)
                        .foregroundStyle(line.hasPrefix("---") ? Color.accentColor : Color.primary)
                }
            }
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .frame(minWidth: 420, minHeight: 480)
    }
}
