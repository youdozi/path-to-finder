// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PathToFinder",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "PathCore"),
        .executableTarget(name: "PathToFinder", dependencies: ["PathCore"]),
        .testTarget(name: "PathCoreTests", dependencies: ["PathCore"])
    ]
)
