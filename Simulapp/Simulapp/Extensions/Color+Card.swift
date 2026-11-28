import SimCore
import SwiftUI

extension Color {
    static func card(_ color: CardColor?) -> Color {
        switch color {
        case .red: .cardRed
        case .blue: .cardBlue
        case .green: .cardGreen
        case .yellow: .cardYellow
        case nil: .gray
        }
    }

    static func winRate(_ score: Double) -> Color {
        score >= 0.5 ? .cardGreen : .cardRed
    }
}

extension CardKind {
    var symbol: String {
        switch self {
        case .legend: "crown.fill"
        case .unit: "person.fill"
        case .gear: "wrench.and.screwdriver.fill"
        case .program: "cpu.fill"
        }
    }
}
