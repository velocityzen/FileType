// swift-tools-version: 6.4
import PackageDescription

/// Async functions run on the actor of the caller, as in the fp-swift packages.
let settings: [SwiftSetting] = [
    .enableUpcomingFeature("NonisolatedNonsendingByDefault")
]

let package = Package(
    name: "FileType",
    platforms: [
        .macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27),
    ],
    products: [
        .library(
            name: "FileType",
            targets: ["FileType"]
        )
    ],
    dependencies: [
        // Before version 1.0, a new minor version can change the API
        .package(url: "https://github.com/velocityzen/Bytes", .upToNextMinor(from: "0.4.0")),
        .package(url: "https://github.com/velocityzen/fp-swift", from: "4.9.0"),
        .package(url: "https://github.com/velocityzen/fp-swift-bracket", from: "3.0.3"),
        // Property-based tests. Only a test target uses this package.
        .package(url: "https://github.com/velocityzen/hegel-swift", from: "0.53.0"),
    ],
    targets: [
        .systemLibrary(
            name: "FTZlib",
            providers: [
                .apt(["zlib1g-dev"]),
                .brew(["zlib"]),
            ]
        ),
        .target(
            name: "FileType",
            dependencies: [
                "FTZlib",
                .product(name: "Bytes", package: "Bytes"),
                .product(name: "FP", package: "fp-swift"),
                .product(name: "FPBracket", package: "fp-swift-bracket"),
            ],
            swiftSettings: settings
        ),
        // The fixtures and the files that the tests make. Only the test targets use this.
        .target(
            name: "SampleFiles",
            path: "Tests/SampleFiles",
            swiftSettings: settings
        ),
        .testTarget(
            name: "FileTypeTests",
            dependencies: [
                "FileType", "SampleFiles",
                .product(name: "Bytes", package: "Bytes"),
            ],
            swiftSettings: settings
        ),
        // The engine of Hegel is available only on macOS and Linux. On the other platforms this
        // target is empty, because each file is behind `#if os(macOS) || os(Linux)`.
        .testTarget(
            name: "FileTypePropertyTests",
            dependencies: [
                "FileType", "SampleFiles",
                .product(name: "Bytes", package: "Bytes"),
                .product(
                    name: "HegelTesting",
                    package: "hegel-swift",
                    condition: .when(platforms: [.macOS, .linux])
                ),
            ],
            swiftSettings: settings
        ),
    ],
    swiftLanguageModes: [.v6]
)
