import SwiftUI

extension View {
    func sheetFrame() -> some View {
        #if os(macOS)
        frame(minWidth: 480, idealWidth: 560, minHeight: 560, idealHeight: 680)
        #else
        self
        #endif
    }
}
