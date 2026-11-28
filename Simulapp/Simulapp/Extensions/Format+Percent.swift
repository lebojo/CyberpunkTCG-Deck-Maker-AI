import Foundation

extension Double {
    var percentText: String {
        formatted(.percent.precision(.fractionLength(1)))
    }

    var pointsText: String {
        (self * 100).formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()))
    }
}

extension Optional where Wrapped == Double {
    var percentText: String {
        map(\.percentText) ?? "–"
    }

    var pointsText: String {
        map(\.pointsText) ?? "–"
    }
}

extension Int {
    func share(of whole: Int) -> Double? {
        whole == 0 ? nil : Double(self) / Double(whole)
    }
}
