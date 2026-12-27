import Benchmark
import FileType
import Foundation

// These benchmarks measure `FileType.detect` with bytes in memory, with files, and in one group.
//
// The large files show whether a detection reads only what it needs. If it does, a large ZIP file
// takes about as long and as much memory as a small one. A PDF file is searched to its end, so only
// its memory can stay the same.
//
// The files are in the disk cache after the warmup. The name with "(baseline)" is the minimum: it
// opens a file and reads the first 64 bytes.
//
// Each call that reads a file has an autorelease pool. `FileHandle` returns objects that stay in
// memory until a pool ends. Without a pool, the peak memory grows with the number of calls.

let benchmarks: @Sendable () -> Void = {
    Benchmark("read the start (baseline)", configuration: .detection()) { benchmark in
        let url = Sample.all[0].url
        for _ in benchmark.scaledIterations {
            try autoreleasepool {
                let file = try FileHandle(forReadingFrom: url)
                blackHole(try file.read(upToCount: 64))
                try file.close()
            }
        }
    }

    for sample in Sample.all {
        Benchmark("detect in data", configuration: .detection(["format": sample.format])) {
            benchmark,
            data in
            for _ in benchmark.scaledIterations {
                blackHole(FileType.detect(in: data))
            }
        } setup: {
            try sample.data()
        }

        Benchmark("detect in file", configuration: .detection(["format": sample.format])) {
            benchmark in
            for _ in benchmark.scaledIterations {
                blackHole(try autoreleasepool { try FileType.read(from: sample.url).get() })
            }
        }
    }

    // Comics and azw2cbz make this call for each record of a book. Many records are no image.
    for sample in Sample.all where ["JPEG", "unknown"].contains(sample.format) {
        Benchmark("detect an image in data", configuration: .detection(["format": sample.format])) {
            benchmark,
            data in
            for _ in benchmark.scaledIterations {
                blackHole(FileType.detect(in: data, matching: .image))
            }
        } setup: {
            try sample.data()
        }
    }

    for format in [LargeFile.Format.zip, .pdf] {
        for (name, size, scaling) in [
            ("64 KB", 64 << 10, BenchmarkScalingFactor.kilo), ("64 MB", 64 << 20, .one),
        ] {
            let file = LargeFile(format, size: size)
            Benchmark(
                "detect in file by size",
                configuration: .detection(
                    ["format": format.rawValue, "size": name],
                    scaling: scaling
                )
            ) { benchmark in
                for _ in benchmark.scaledIterations {
                    blackHole(try autoreleasepool { try FileType.read(from: file.url).get() })
                }
            } setup: {
                try file.create()
            } teardown: {
                file.remove()
            }
        }
    }
}
