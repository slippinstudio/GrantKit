// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "GrantKit",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "GrantKit",
            targets: ["GrantKit"]
        )
    ],
    targets: [
        .target(
            name: "GrantKit",
            path: "Sources/GrantKit"
        ),
        .testTarget(
            name: "GrantKitTests",
            dependencies: ["GrantKit"],
            path: "Tests/GrantKitTests"
        )
    ]
)
