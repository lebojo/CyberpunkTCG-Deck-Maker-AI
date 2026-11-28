import CoreGraphics
import Observation

@Observable
final class CardDragSession {
    private(set) var dragged: DraggedCard?
    private(set) var location: CGPoint = .zero
    private(set) var hoveredZone: DropZone?
    private(set) var validZones: Set<DropZone> = []
    @ObservationIgnored private var frames: [DropZone: CGRect] = [:]

    var registeredZones: [DropZone] { Array(frames.keys) }

    func register(_ zone: DropZone, frame: CGRect) {
        frames[zone] = frame
    }

    func unregister(_ zone: DropZone) {
        frames[zone] = nil
    }

    func begin(_ card: DraggedCard, validZones zones: Set<DropZone>) {
        dragged = card
        validZones = zones
    }

    func move(to point: CGPoint) {
        location = point
        let zone = zone(at: point)
        if zone != hoveredZone { hoveredZone = zone }
    }

    func finish() -> DropZone? {
        let zone = hoveredZone
        cancel()
        return zone
    }

    func cancel() {
        guard dragged != nil else { return }
        dragged = nil
        hoveredZone = nil
        validZones = []
    }

    func highlight(for zone: DropZone?) -> DropHighlight {
        guard let zone, validZones.contains(zone) else { return .none }
        return hoveredZone == zone ? .targeted : .available
    }

    func isDragging(_ drag: BoardDrag?) -> Bool {
        drag != nil && dragged?.drag == drag
    }

    private func zone(at point: CGPoint) -> DropZone? {
        validZones
            .compactMap { zone in frames[zone].map { (zone: zone, frame: $0) } }
            .filter { $0.frame.contains(point) }
            .min { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }?
            .zone
    }
}
