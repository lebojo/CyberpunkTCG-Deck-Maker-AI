import SwiftUI

struct SpinEffect: ViewModifier {
    let degrees: Double
    let scale: CGFloat

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(degrees))
            .scaleEffect(scale)
    }
}

struct FlipEffect: ViewModifier {
    let degrees: Double

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(degrees), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
            .opacity(abs(degrees) >= 90 ? 0 : 1)
    }
}

extension AnyTransition {
    static func cardArrival(fromTop: Bool) -> AnyTransition {
        .asymmetric(
            insertion: .scale(scale: 0.4, anchor: fromTop ? .top : .bottom)
                .combined(with: .offset(y: fromTop ? -40 : 40))
                .combined(with: .opacity),
            removal: .modifier(active: SpinEffect(degrees: fromTop ? -25 : 25, scale: 0.3), identity: SpinEffect(degrees: 0, scale: 1))
                .combined(with: .opacity)
        )
    }

    static var handCard: AnyTransition {
        .asymmetric(
            insertion: .offset(y: 120).combined(with: .opacity),
            removal: .offset(y: -80).combined(with: .scale(scale: 1.15)).combined(with: .opacity)
        )
    }

    static var dieRoll: AnyTransition {
        .asymmetric(
            insertion: .modifier(active: SpinEffect(degrees: -270, scale: 0.1), identity: SpinEffect(degrees: 0, scale: 1)).combined(with: .opacity),
            removal: .modifier(active: SpinEffect(degrees: 180, scale: 0.1), identity: SpinEffect(degrees: 0, scale: 1)).combined(with: .opacity)
        )
    }

    static var token: AnyTransition {
        .scale(scale: 0.2).combined(with: .opacity)
    }

    static var cardFlip: AnyTransition {
        .asymmetric(
            insertion: .modifier(active: FlipEffect(degrees: -90), identity: FlipEffect(degrees: 0)),
            removal: .modifier(active: FlipEffect(degrees: 90), identity: FlipEffect(degrees: 0))
        )
    }
}
