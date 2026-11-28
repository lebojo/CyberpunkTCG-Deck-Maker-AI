import SwiftUI

struct NumberField<Value: BinaryInteger>: View {
    let title: String
    @Binding var value: Value
    var minimum: Value = 1

    var body: some View {
        LabeledContent(title) {
            TextField(title, value: clamped, format: IntegerFormatStyle<Value>().grouping(.never))
                .multilineTextAlignment(.trailing)
                .labelsHidden()
                .frame(maxWidth: 140)
        }
    }

    private var clamped: Binding<Value> {
        Binding(get: { value }, set: { value = max(minimum, $0) })
    }
}
