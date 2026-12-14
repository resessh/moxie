// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MoxieCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MoxieCore", targets: ["MoxieCore"]),
    ],
    targets: [
        .target(name: "MoxieCore"),
        .testTarget(name: "MoxieCoreTests", dependencies: ["MoxieCore"]),
    ]
)
