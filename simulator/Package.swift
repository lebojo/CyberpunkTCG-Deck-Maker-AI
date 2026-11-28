// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DeckSim",
    platforms: [.macOS(.v13), .iOS(.v17)],
    products: [
        .executable(name: "DeckSim", targets: ["DeckSim"]),
        .executable(name: "FetchCards", targets: ["FetchCards"]),
        .library(name: "SimCore", targets: ["SimCore"]),
        .library(name: "SimRunner", targets: ["SimRunner"]),
    ],
    targets: [
        .target(name: "SimCore", path: "Sources/SimCore", resources: [.process("Resources")]),
        .target(name: "SimRunner", dependencies: ["SimCore"], path: "Sources/SimRunner"),
        .target(name: "SimTerminal", dependencies: ["SimCore"], path: "Sources/SimTerminal"),
        .executableTarget(name: "DeckSim", dependencies: ["SimCore", "SimRunner", "SimTerminal"], path: "Sources/DeckSim"),
        .executableTarget(name: "FetchCards", path: "Sources/FetchCards"),
        .testTarget(name: "SimCoreTests", dependencies: ["SimCore", "SimRunner", "SimTerminal"], path: "Tests/SimCoreTests"),
    ]
)
