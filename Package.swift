// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tidal",
    platforms: [.macOS(.v15)],
    products: [.executable(name: "Tidal", targets: ["Tidal"])],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        .executableTarget(
            name: "Tidal",
            dependencies: [.product(name: "GRDB", package: "GRDB.swift")]
        ),
    ]
)
