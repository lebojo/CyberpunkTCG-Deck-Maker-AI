// swift-tools-version: 6.0
import PackageDescription

let optimizedInDebug: [SwiftSetting] = [.unsafeFlags(["-O"], .when(configuration: .debug))]

let package = Package(
    name: "DeckSim",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [
        .executable(name: "DeckSim", targets: ["DeckSim"]),
        .executable(name: "FetchCards", targets: ["FetchCards"]),
        .executable(name: "SiteBridge", targets: ["SiteBridge"]),
        .executable(name: "ValueData", targets: ["ValueData"]),
        .library(name: "SimCore", targets: ["SimCore"]),
        .library(name: "SimRunner", targets: ["SimRunner"]),
    ],
    targets: [
        .target(name: "SimCore", path: "Sources/SimCore", resources: [.process("Resources")], swiftSettings: optimizedInDebug),
        .target(name: "SimRunner", dependencies: ["SimCore"], path: "Sources/SimRunner", swiftSettings: optimizedInDebug),
        .target(name: "SimTerminal", dependencies: ["SimCore"], path: "Sources/SimTerminal"),
        .executableTarget(name: "DeckSim", dependencies: ["SimCore", "SimRunner", "SimTerminal"], path: "Sources/DeckSim"),
        .executableTarget(name: "FetchCards", path: "Sources/FetchCards"),
        .executableTarget(name: "SiteBridge", dependencies: ["SimCore"], path: "Sources/SiteBridge"),
        .executableTarget(name: "ValueData", dependencies: ["SimCore"], path: "Sources/ValueData"),
        .testTarget(name: "SimCoreTests", dependencies: ["SimCore", "SimRunner", "SimTerminal"], path: "Tests/SimCoreTests", exclude: ["Resources"]),
    ]
)
