// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SuperSimpleDiskBar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "DiskBar"),
        .testTarget(name: "DiskBarTests", dependencies: ["DiskBar"]),
    ]
)
