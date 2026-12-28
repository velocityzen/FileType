import FileType
import Foundation

/// A file of any size that exists only while a benchmark runs.
struct LargeFile: Sendable {
    /// The format of the file. The raw value is its name in the results.
    enum Format: String {
        case zip = "ZIP"
        case pdf = "PDF"
    }

    let format: Format
    /// The size of the content, in bytes.
    let size: Int
    let url: URL

    init(_ format: Format, size: Int) {
        self.format = format
        self.size = size
        self.url = URL.temporaryDirectory
            .appending(path: "filetype-benchmark-\(UUID().uuidString).\(format.rawValue)")
    }

    /// Creates the file, and makes sure that FileType detects the expected type.
    ///
    /// This function writes the file in small parts, because the benchmark also measures the memory
    /// of the process.
    func create() throws {
        try Data().write(to: url)
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }

        let sample = try Data(
            contentsOf: Sample.fixtureURL(named: format == .zip ? "fixture.jpg" : "fixture.pdf")
        )
        try file.write(contentsOf: format == .zip ? zipStart : Data())
        for offset in stride(from: 0, to: size, by: sample.count) {
            try file.write(contentsOf: sample.prefix(size - offset))
        }
        try file.write(contentsOf: format == .zip ? zipEnd : Data())

        let found = try FileType.read(from: url).get()?.type
        precondition(found == (format == .zip ? .zip : .pdf), "\(url.path()) has another type")
    }

    /// Removes the file.
    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

// A ZIP archive with one entry, which is not compressed. Its checksum is zero, because FileType
// does not read checksums.
extension LargeFile {
    private var name: Data { Data("photos.bin".utf8) }

    /// The fields that both headers of the entry have in common, from the version to the lengths.
    private var fields: Data {
        littleEndian(20, count: 2) + Data(count: 12) + littleEndian(size, count: 4)
            + littleEndian(size, count: 4) + littleEndian(name.count, count: 2)
            + littleEndian(0, count: 2)
    }

    /// The header before the content of the entry.
    private var zipStart: Data {
        Data([0x50, 0x4B, 0x03, 0x04]) + fields + name
    }

    /// The directory of the archive and its end record.
    private var zipEnd: Data {
        let directory =
            Data([0x50, 0x4B, 0x01, 0x02]) + littleEndian(20, count: 2) + fields + Data(count: 14)
            + name
        return directory + Data([0x50, 0x4B, 0x05, 0x06]) + littleEndian(0, count: 4)
            + littleEndian(1, count: 2)
            + littleEndian(1, count: 2) + littleEndian(directory.count, count: 4)
            + littleEndian(zipStart.count + size, count: 4)
            + littleEndian(0, count: 2)
    }

    /// Returns the given number of bytes of a value, with the least significant byte first.
    private func littleEndian(_ value: Int, count: Int) -> Data {
        Data((0..<count).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
    }
}
