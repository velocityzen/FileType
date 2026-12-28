import Benchmark
import FileType
import Foundation

// These benchmarks measure a detection from bytes in memory, from a file, and in some MIME groups.
//
// The large files show whether a detection reads only what it needs. If it does, a large ZIP file
// takes about the same time and memory as a small one. For a PDF file, only the memory can stay the
// same, because a detection searches the whole file.
//
// The benchmark with "(baseline)" in its name shows the lowest possible cost: it opens a file and
// reads the first 64 bytes. After the warmup, all files are in the disk cache.
//
// Each call that reads a file has its own autorelease pool, because `FileHandle` returns objects
// that stay in memory until a pool ends. Without the pool, the peak memory grows with the number of
// calls.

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

    // Apps that read e-books make this call for each record of a book, and many are not images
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

    // The JPEG is in one of the groups, and the PDF is in another group
    for sample in Sample.all where ["JPEG", "PDF", "unknown"].contains(sample.format) {
        Benchmark("detect media in data", configuration: .detection(["format": sample.format])) {
            benchmark,
            data in
            for _ in benchmark.scaledIterations {
                blackHole(FileType.detect(in: data, matching: [.image, .audio, .video]))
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
