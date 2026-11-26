// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "notch-cat",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "KitsuCore"),
        .executableTarget(name: "kitsud", dependencies: ["KitsuCore"]),
        .executableTarget(name: "Kitsu", dependencies: ["KitsuCore"], path: "Sources/KitsuApp"),
        .executableTarget(name: "kitsu-host", dependencies: ["KitsuCore"], path: "Sources/KitsuHost"),
        .testTarget(name: "KitsuCoreTests", dependencies: ["KitsuCore"]),
    ],
    swiftLanguageModes: [.v5]
)
