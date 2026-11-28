import SwiftUI

extension Font {
    static let heroNumber = Font.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit()
    static let statNumber = Font.system(.title3, design: .rounded, weight: .bold).monospacedDigit()
    static let zoneTitle = Font.system(.headline, design: .rounded, weight: .bold)
    static let pill = Font.system(.caption, design: .rounded, weight: .semibold).monospacedDigit()
    static let badge = Font.system(.caption2, design: .rounded, weight: .heavy).monospacedDigit()
    static let cardTitle = Font.system(.title2, design: .rounded, weight: .bold)
    static let tileName = Font.system(size: 10, weight: .semibold, design: .rounded)
    static let logLine = Font.system(.caption, design: .monospaced)
}
