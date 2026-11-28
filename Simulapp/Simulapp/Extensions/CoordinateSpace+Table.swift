import SwiftUI

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    nonisolated static var table: NamedCoordinateSpace { .named("table") }
}
