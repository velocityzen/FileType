# Benchmarks

These benchmarks measure FileType. They use [ordo-one/benchmark](https://github.com/ordo-one/benchmark). They are in a package of their own, so FileType does not depend on the benchmark package.

Each benchmark records time, instructions, system calls, allocations, and the retains and releases of objects. These values are for one call. The peak memory is the largest memory of the process while the benchmark ran. Each call that reads a file has an autorelease pool, so the peak shows the memory of one call.

## Benchmarks in the suite

| Name | What it measures |
| --- | --- |
| `detect in data` | `FileType.detect(in:)` with a fixture in memory |
| `detect in file` | `FileType.detect(contentsOf:)` with the same fixture |
| `detect an image in data` | `FileType.detect(in:matching: .image)` with a JPEG and with a file of an unknown type |
| `detect in file by size` | `FileType.detect(contentsOf:)` with a ZIP and a PDF of 64 KB and of 64 MB |
| `read the start (baseline)` | the minimum: it opens a file, reads its first 64 bytes and closes it |

The fixtures are a JPEG, a PNG, a DOCX, a PDF, an XML, an MP3 and a file of an unknown type. Each one takes a different way through the rules. [Sample.swift](Benchmarks/DetectionBenchmarks/Sample.swift) says which way.

The files by size show whether a detection reads only what it needs. If it does, a ZIP of 64 MB takes about as long and as much memory as a ZIP of 64 KB. A PDF is searched to its end, so only its memory can stay the same.

The setup of a benchmark makes the large files in the temporary directory, and its teardown removes them. All files are in the disk cache after the warmup.

## Run the benchmarks

You need Swift 6.4 or later. Run these commands in this directory. All benchmarks together take about one minute.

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

Baselines are in `.benchmarkBaselines/`. Git ignores them, because you can compare them only on the computer that recorded them.

Look at the allocations, the retains and the releases first. They are almost the same in each run of the same code. Times change with the load of the computer.

`baseline check` fails only if one of those counts changes by more than 5 percent:

```bash
swift package benchmark baseline check before
```

## Continuous integration

The [Benchmarks workflow](../.github/workflows/benchmarks.yml) compares each push to `master` with the commit before it, and each pull request with its base branch. The summary of the job shows the change of every metric. The job fails if a checked count gets worse.
