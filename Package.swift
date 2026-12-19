// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tidal",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "Tidal", targets: ["Tidal"]),
        .executable(name: "tidal-import", targets: ["tidal-import"]),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        // Data and rules. No UI, so it can be tested without a window.
        .target(
            name: "TidalCore",
            dependencies: [.product(name: "GRDB", package: "GRDB.swift")]
        ),
        .executableTarget(
            name: "Tidal",
            dependencies: ["TidalCore"]
        ),
        .executableTarget(
            name: "tidal-import",
            dependencies: ["TidalCore"]
        ),
        .testTarget(
            name: "TidalCoreTests",
            dependencies: ["TidalCore"]
        ),
    ]
)
