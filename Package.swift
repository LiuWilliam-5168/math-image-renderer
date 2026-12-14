// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MathImageRenderer",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "MathImageRenderer",
            path: "Sources/MathImageRenderer",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
