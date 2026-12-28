// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DerbyCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "DerbyCore", targets: ["DerbyCore"])
    ],
    targets: [
        .target(name: "DerbyCore"),
        .testTarget(name: "DerbyCoreTests", dependencies: ["DerbyCore"])
    ]
)
