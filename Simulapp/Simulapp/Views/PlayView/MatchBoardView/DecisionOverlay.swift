import SimCore
import SwiftUI

struct DecisionOverlay: View {
    @Environment(MatchModel.self) private var match

    let snapshot: GameSnapshot
    let handWidth: CGFloat

    var body: some View {
        switch match.pending {
        case .mulligan:
            MulliganPanel(hand: snapshot.me.hand, width: handWidth)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
        case .reaction(let attack, let stage, let options):
            CenteredPanel {
                ReactionPanel(attack: attack, stage: stage, options: options)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        case .stealGig(let gigs, let remaining):
            CenteredPanel {
                StealGigPanel(gigs: gigs, remaining: remaining)
            }
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        default:
            EmptyView()
        }
    }
}

struct MulliganPanel: View {
    @Environment(MatchModel.self) private var match

    let hand: [Int]
    let width: CGFloat

    var body: some View {
        VStack(spacing: 16) {
            Label("Votre main de départ", systemImage: "hand.raised.fill").font(.title2.bold())
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(hand.enumerated()), id: \.offset) { _, id in
                        CardTile(cardId: id, width: width)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            HStack {
                Button("Mulligan", systemImage: "arrow.triangle.2.circlepath") { match.answer(.keep(false)) }
                    .buttonStyle(.bordered)
                Button("Garder", systemImage: "hand.thumbsup.fill") { match.answer(.keep(true)) }
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .padding(24)
        .background(.regularMaterial, in: .rect(cornerRadius: 28))
        .shadow(radius: 30)
        .padding()
    }
}

struct CenteredPanel<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack {
            Spacer()
            content
            Spacer()
            Spacer()
        }
    }
}

struct ReactionPanel: View {
    @Environment(CardLibrary.self) private var cards

    let attack: IncomingAttack
    let stage: ReactionStage
    let options: [ReactionOption]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CardTile(cardId: attack.attackerCardId, width: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline).font(.headline).foregroundStyle(attack.byRival ? Color.red : Color.primary)
                    Text(description).font(.subheadline)
                }
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(options) { option in
                        ReactionButton(option: option)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .controlSize(.large)
        }
        .padding(18)
        .background(.regularMaterial, in: .rect(cornerRadius: 22))
        .shadow(radius: 20)
        .padding(.horizontal)
        .frame(maxWidth: 680)
    }

    private var headline: String {
        switch stage {
        case .attackDeclared: "L'IA attaque !"
        case .fight: "Combat : jouer un Quick ?"
        }
    }

    private var description: String {
        let attacker = "\(cards.data(attack.attackerCardId).name) (\(attack.power))"
        let defender = attack.targetCardId.map { cards.data($0).name } ?? "un Unit"
        switch (stage, attack.target) {
        case (.fight, _): return "\(attacker) contre \(defender)."
        case (.attackDeclared, .gigs): return "\(attacker) vise vos Gigs : \(attack.steals) volé(s) si rien ne réagit."
        case (.attackDeclared, .unit): return "\(attacker) attaque \(defender)."
        }
    }
}

struct ReactionButton: View {
    @Environment(MatchModel.self) private var match

    let option: ReactionOption

    var body: some View {
        if option.category == .pass {
            Button(option.title, systemImage: option.category.symbol) { match.answer(.reaction(option)) }
                .buttonStyle(.bordered)
        } else {
            Button(option.title, systemImage: option.category.symbol) { match.answer(.reaction(option)) }
                .buttonStyle(.borderedProminent)
                .tint(option.category.tint)
        }
    }
}

struct StealGigPanel: View {
    @Environment(MatchModel.self) private var match

    let gigs: [Gig]
    let remaining: Int

    var body: some View {
        VStack(spacing: 14) {
            Label(remaining > 1 ? "Choisissez un Gig à voler (\(remaining) restants)" : "Choisissez le Gig à voler",
                  systemImage: "bolt.horizontal.fill")
                .font(.headline)
            HStack(spacing: 10) {
                ForEach(Array(gigs.enumerated()), id: \.offset) { index, gig in
                    Button {
                        match.answer(.gig(index))
                    } label: {
                        DieBadge(sides: gig.sides, value: gig.value).scaleEffect(1.3).padding(8)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(20)
        .background(.regularMaterial, in: .rect(cornerRadius: 22))
        .shadow(radius: 20)
        .padding(.horizontal)
    }
}

extension ReactionOption.Category {
    var symbol: String {
        switch self {
        case .pass: "xmark.shield"
        case .block: "shield.fill"
        case .call: "crown.fill"
        case .quick: "bolt.fill"
        }
    }

    var tint: Color {
        switch self {
        case .pass, .block: .accentColor
        case .call: .cardYellow
        case .quick: .cardBlue
        }
    }
}
