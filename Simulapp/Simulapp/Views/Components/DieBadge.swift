import SwiftUI

struct DieBadge: View {
    let sides: Int
    var value: Int?

    var body: some View {
        VStack(spacing: 0) {
            if let value {
                Text(String(value))
                    .font(.statNumber)
                    .contentTransition(.numericText(value: Double(value)))
            }
            Text("d\(sides)")
                .font(.badge)
                .foregroundStyle(value == nil ? .primary : .secondary)
        }
        .frame(width: value == nil ? 30 : 40, height: value == nil ? 30 : 44)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .fill(value == nil ? AnyShapeStyle(.quaternary) : AnyShapeStyle(Color.accentColor.opacity(0.18)))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(value == nil ? AnyShapeStyle(.clear) : AnyShapeStyle(Color.accentColor), lineWidth: 1.5)
        }
    }
}
