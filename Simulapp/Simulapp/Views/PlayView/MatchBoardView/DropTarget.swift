import SwiftUI

struct DropTarget: ViewModifier {
    @Environment(CardDragSession.self) private var session

    let zone: DropZone?

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .table)
            } action: { frame in
                if let zone { session.register(zone, frame: frame) }
            }
            .onDisappear {
                if let zone { session.unregister(zone) }
            }
    }
}

extension View {
    func dropTarget(_ zone: DropZone?) -> some View {
        modifier(DropTarget(zone: zone))
    }
}
