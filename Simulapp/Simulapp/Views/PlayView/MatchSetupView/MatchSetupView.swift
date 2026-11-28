import SimRunner
import SwiftUI

struct MatchSetupView: View {
    @AppStorage("match.humanDeck") private var humanDeck = DeckChoice.unselected
    @AppStorage("match.aiDeck") private var aiDeck = DeckChoice.random
    @AppStorage("match.ai") private var ai = SeatAI.search
    @AppStorage("match.blockLookahead") private var blockLookahead = false
    @AppStorage("match.bluff") private var bluff = false
    @AppStorage("match.first") private var first = FirstPlayerChoice.random

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                SetupHero()
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 16) {
                        DeckSlotCard(selection: $humanDeck, role: "Vous", symbol: "person.fill")
                        VersusBadge()
                        DeckSlotCard(selection: $aiDeck, role: "IA", symbol: "cpu.fill")
                    }
                    .frame(minWidth: 680)
                    VStack(spacing: 12) {
                        DeckSlotCard(selection: $humanDeck, role: "Vous", symbol: "person.fill")
                        VersusBadge()
                        DeckSlotCard(selection: $aiDeck, role: "IA", symbol: "cpu.fill")
                    }
                }
                OpponentSettingsCard(ai: $ai, blockLookahead: $blockLookahead, bluff: $bluff, first: $first)
                StartMatchButton(humanDeck: humanDeck, aiDeck: aiDeck,
                                 setup: MatchSetup(ai: ai, blockLookahead: blockLookahead, bluff: bluff, first: first))
            }
            .padding()
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
    }
}

struct SetupHero: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 40))
                .foregroundStyle(.tint)
            Text("Affronter l'IA").font(.largeTitle.bold())
            Text("Mulligan, actions et blocages : c'est vous qui décidez.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top)
    }
}

struct VersusBadge: View {
    var body: some View {
        Text("VS")
            .font(.system(.title2, design: .rounded, weight: .black))
            .foregroundStyle(.tint)
            .padding(12)
            .background(.tint.opacity(0.15), in: .circle)
            .frame(maxHeight: .infinity)
    }
}

struct StartMatchButton: View {
    @Environment(MatchModel.self) private var match
    @Environment(DeckLibrary.self) private var library
    @Environment(CardLibrary.self) private var cards

    let humanDeck: DeckChoice
    let aiDeck: DeckChoice
    let setup: MatchSetup

    private var pool: [DeckEntry] { library.entries.filter(\.isValid) }

    private var isReady: Bool {
        humanDeck.resolve(in: pool) != nil && aiDeck.resolve(in: pool) != nil
    }

    var body: some View {
        Button {
            guard let human = humanDeck.resolve(in: pool), let ai = aiDeck.resolve(in: pool) else { return }
            match.start(human: human, ai: ai, setup: setup, catalog: cards.catalog)
        } label: {
            Label("Commencer la partie", systemImage: "play.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!isReady)
    }
}
