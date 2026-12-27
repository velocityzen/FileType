// swift-tools-version: 6.4

import PackageDescription

// This is a separate package, so that FileType does not depend on the benchmark package. To run the
// benchmarks, use `swift package benchmark` in this directory.
let package = Package(
    name: "filetype-benchmarks",
    platforms: [.macOS(.v27)],
    dependencies: [
        .package(name: "FileType", path: ".."),
        .package(
            url: "https://github.com/ordo-one/benchmark",
            .upToNextMajor(from: "1.38.1")
        ),
    ],
    targets: [
        // The benchmark plugin looks for its programs in Benchmarks/
        .executableTarget(
            name: "DetectionBenchmarks",
            dependencies: [
                .product(name: "FileType", package: "FileType"),
                .product(name: "Benchmark", package: "benchmark"),
            ],
            path: "Benchmarks/DetectionBenchmarks",
            swiftSettings: [.swiftLanguageMode(.v6)],
            plugins: [
                .plugin(name: "BenchmarkPlugin", package: "benchmark")
            ]
        )
    ]
)
