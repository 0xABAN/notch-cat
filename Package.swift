// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "notch-cat",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "NotchCatCore"),
        .executableTarget(name: "notchcatd", dependencies: ["NotchCatCore"]),
        .executableTarget(name: "NotchCat", dependencies: ["NotchCatCore"], path: "Sources/NotchCatApp"),
        .executableTarget(name: "notchcat-host", dependencies: ["NotchCatCore"], path: "Sources/NotchCatHost"),
        .testTarget(name: "NotchCatCoreTests", dependencies: ["NotchCatCore"]),
    ],
    swiftLanguageModes: [.v5]
)
