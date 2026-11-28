import SwiftUI

struct PlayView: View {
    @Environment(MatchModel.self) private var match

    var body: some View {
        Group {
            if match.snapshot == nil && !match.isPlaying {
                MatchSetupView()
            } else {
                MatchBoardView()
            }
        }
        .navigationTitle("Jouer contre l'IA")
        .toolbarTitleDisplayMode(.inline)
    }
}
