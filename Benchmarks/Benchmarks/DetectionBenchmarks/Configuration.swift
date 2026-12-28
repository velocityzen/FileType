import Benchmark

/// The metrics that every benchmark records.
///
/// Each value is for one call of the measured function, except the peak memory. The peak memory is
/// the largest amount of memory that the process used during the benchmark.
private let detectionMetrics: [BenchmarkMetric] = [
    .wallClock,
    .cpuTotal,
    .throughput,
    .instructions,
    .syscalls,
    .peakMemoryResident,
    .mallocCountTotal,
    .mallocBytesCount,
    .objectAllocCount,
    .retainCount,
    .releaseCount,
]

/// The metrics that can cause `baseline check` to fail.
///
/// These counts are almost the same in each run of the same code. Times are not in this list,
/// because they depend on the load of the computer and on the disk cache.
private let checkedMetrics: Set<BenchmarkMetric> = [
    .mallocCountTotal,
    .objectAllocCount,
    .retainCount,
    .releaseCount,
]

/// The maximum change in the median of a checked metric, in percent.
private let tolerance = 5.0

extension Benchmark.Configuration {
    /// Returns the configuration for a benchmark.
    ///
    /// - Parameters:
    ///   - tags: The tags of the benchmark.
    ///   - scaling: The number of calls in one sample. The benchmark must make these calls in a
    ///     loop over `benchmark.scaledIterations`. For calls that take microseconds, use `.kilo`,
    ///     so that the measurement itself has little effect. For calls that take a millisecond or
    ///     more, use `.one`.
    static func detection(
        _ tags: [String: String] = [:],
        scaling: BenchmarkScalingFactor = .kilo
    ) -> Self {
        .init(
            metrics: detectionMetrics,
            tags: tags,
            warmupIterations: 5,
            scalingFactor: scaling,
            maxDuration: .seconds(1),
            maxIterations: 10_000,
            thresholds: Dictionary(
                uniqueKeysWithValues: detectionMetrics.map { metric in
                    let isChecked = checkedMetrics.contains(metric)
                    return (
                        metric, BenchmarkThresholds(relative: isChecked ? [.p50: tolerance] : [:])
                    )
                }
            )
        )
    }
}
