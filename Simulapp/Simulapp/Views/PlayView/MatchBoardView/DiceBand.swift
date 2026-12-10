import SimCore
import SwiftUI

struct DiceBand: View {
    @Environment(MatchModel.self) private var match

    let snapshot: GameSnapshot

    var body: some View {
        VStack(spacing: 6) {
            RivalGigsRow(gigs: snapshot.rival.gigs, fixer: snapshot.rival.fixer)
            TurnTicker(snapshot: snapshot, line: match.recentLines.last ?? "")
            MyGigsRow(gigs: snapshot.me.gigs, fixer: snapshot.me.fixer)
            if case .gigDie(let options) = match.pending {
                DieChoiceButtons(options: options)
                    .transition(.token)
            }
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(.ultraThinMaterial.opacity(0.6), in: .rect(cornerRadius: 18))
    }
}

struct RivalGigsRow: View {
    @Environment(CardDragSession.self) private var session

    let gigs: [Gig]
    let fixer: [Int]

    var body: some View {
        let highlight = session.highlight(for: .rivalGigs)
        HStack(spacing: 6) {
            Text("IA \(gigs.count)/7").font(.pill).frame(width: 64, alignment: .leading)
            GigDiceList(gigs: gigs)
            Spacer(minLength: 4)
            FixerDice(fixer: fixer)
        }
        .padding(6)
        .background(highlight.isTargeted ? Color.red.opacity(0.25) : Color.clear, in: .rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(highlight.isActive ? AnyShapeStyle(Color.red) : AnyShapeStyle(.clear), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
        }
        .overlay {
            if highlight.isTargeted {
                Label("Voler des Gigs", systemImage: "bolt.horizontal.fill").font(.headline).foregroundStyle(.red)
            }
        }
        .animation(.snappy, value: highlight)
        .dropTarget(.rivalGigs)
    }
}

struct MyGigsRow: View {
    let gigs: [Gig]
    let fixer: [Int]

    var body: some View {
        HStack(spacing: 6) {
            Text("Vous \(gigs.count)/7").font(.pill).frame(width: 64, alignment: .leading)
            GigDiceList(gigs: gigs)
            Spacer(minLength: 4)
            FixerDice(fixer: fixer)
        }
        .padding(6)
    }
}

struct GigDiceList: View {
    let gigs: [Gig]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 5) {
                ForEach(gigs.occurrences, id: \.self) { slot in
                    DieBadge(sides: slot.element.sides, value: slot.element.value)
                        .transition(.dieRoll)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

struct FixerDice: View {
    let fixer: [Int]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(fixer, id: \.self) { sides in
                DieBadge(sides: sides).scaleEffect(0.8)
                    .transition(.token)
            }
        }
    }
}

struct DieChoiceButtons: View {
    @Environment(MatchModel.self) private var match

    let options: [Int]

    var body: some View {
        HStack(spacing: 6) {
            Text("Dé à lancer").font(.pill).lineLimit(1)
            ForEach(options, id: \.self) { sides in
                Button("d\(sides)") { match.answer(.die(sides)) }
                    .font(.pill)
                    .buttonStyle(.borderedProminent)
            }
        }
        .fixedSize()
        .padding(4)
        .background(Color.accentColor.opacity(0.15), in: .capsule)
    }
}

struct TurnTicker: View {
    let snapshot: GameSnapshot
    let line: String

    private var myTurn: Bool { snapshot.active == snapshot.viewer }

    var body: some View {
        HStack(spacing: 8) {
            Text("Tour \(snapshot.round)")
                .font(.pill)
                .contentTransition(.numericText(value: Double(snapshot.round)))
            Text(myTurn ? "À vous" : "Tour de l'IA")
                .font(.badge)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(myTurn ? Color.accentColor : Color.secondary.opacity(0.3), in: .capsule)
                .foregroundStyle(myTurn ? Color.black : Color.primary)
            if snapshot.overtime {
                Text("OVERTIME").font(.badge).foregroundStyle(.orange)
            }
            Text(line)
                .font(.logLine)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .id(line)
                .transition(.push(from: .bottom))
            Spacer(minLength: 0)
        }
    }
}
