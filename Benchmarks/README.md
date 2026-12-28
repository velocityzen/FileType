# Benchmarks

These benchmarks measure the speed and the memory of FileType. They use [ordo-one/benchmark](https://github.com/ordo-one/benchmark). They are in a separate package, so FileType itself does not depend on the benchmark library.

Each benchmark records time, instructions, system calls, allocations, and the retains and releases of objects. These values are for one call. The peak memory is the largest amount of memory that the process used during the benchmark. Each call that reads a file has its own autorelease pool, so the peak shows the memory of one call.

## Available benchmarks

| Name | What it measures |
| --- | --- |
| `detect in data` | `FileType.detect(in:)` with a fixture in memory |
| `detect in file` | `FileType.read(from:)` with the same fixture |
| `detect an image in data` | `FileType.detect(in:matching: .image)` with a JPEG and with a file of an unknown type |
| `detect media in data` | `FileType.detect(in:matching:)` for images, audio and video, with a JPEG, a PDF and a file of an unknown type |
| `detect in file by size` | `FileType.read(from:)` with a ZIP and a PDF of 64 KB and of 64 MB |
| `read the start (baseline)` | The lowest possible cost: open a file, read its first 64 bytes and close it |

The fixtures are sample files from the tests: a JPEG, a PNG, a DOCX, a PDF, an XML, an MP3 and a file of an unknown type. Each one takes a different path through the library. [Sample.swift](Benchmarks/DetectionBenchmarks/Sample.swift) describes these paths.

The benchmark `detect in file by size` shows whether a detection reads only what it needs. If it does, a ZIP of 64 MB takes about the same time and memory as a ZIP of 64 KB. For a PDF, only the memory can stay the same, because a detection searches the whole file.

Each benchmark creates its large files in the temporary directory and removes them at the end. After the warmup, all files are in the disk cache.

## Run the benchmarks

You need Swift 6.4 or later. Run all commands in the `Benchmarks` directory. To run all benchmarks, use this command. It takes about one minute:

```bash
swift package --allow-writing-to-package-directory benchmark
```

To run only some benchmarks, give a regular expression that matches the whole name. The tags in parentheses are not part of the name.

```bash
swift package benchmark --filter "detect in file.*"
```

## Compare before and after a change

Record a baseline before the change:

```bash
swift package --allow-writing-to-package-directory benchmark baseline update before
```

After the change, compare the new code with it:

```bash
swift package benchmark baseline compare before
```

The baselines are in `.benchmarkBaselines/`. Git ignores this directory, because you can compare a baseline only on the computer that recorded it.

Look at the allocations, the retains and the releases first. They are almost the same in each run of the same code. The times are less reliable, because they change with the load of the computer.

To test for a change in these counts, use `baseline check`. It fails only if one of them changes by more than 5 percent:

```bash
swift package benchmark baseline check before
```

## Continuous integration

The [Benchmarks workflow](../.github/workflows/benchmarks.yml) compares each push to `main` with the commit before it, and each pull request with its base branch. The summary of the job shows the change in every metric. The job fails if the allocations, the retains or the releases increase by more than 5 percent.
