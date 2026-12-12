// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PhysikCore",
    defaultLocalization: "de",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PhysikCore", targets: ["PhysikCore"])
    ],
    targets: [
        .target(
            name: "PhysikCore",
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "PhysikCoreTests",
            dependencies: ["PhysikCore"]
        ),
    ]
)
