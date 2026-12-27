import FileType
import Foundation

/// A file of any size that exists only while a benchmark runs.
struct LargeFile: Sendable {
    enum Format: String {
        case zip = "ZIP"
        case pdf = "PDF"
    }

    let format: Format
    /// The number of bytes of the content.
    let size: Int
    let url: URL

    init(_ format: Format, size: Int) {
        self.format = format
        self.size = size
        self.url = URL.temporaryDirectory
            .appending(path: "filetype-benchmark-\(UUID().uuidString).\(format.rawValue)")
    }

    /// Writes the file, and makes sure that FileType gives it the expected type.
    ///
    /// This writes small parts, because the memory of the process is one of the results.
    func create() throws {
        try Data().write(to: url)
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }

        let sample = try Data(
            contentsOf: Sample.fixture(format == .zip ? "fixture.jpg" : "fixture.pdf")
        )
        try file.write(contentsOf: format == .zip ? zipStart : Data())
        for offset in stride(from: 0, to: size, by: sample.count) {
            try file.write(contentsOf: sample.prefix(size - offset))
        }
        try file.write(contentsOf: format == .zip ? zipEnd : Data())

        let found = try FileType.read(from: url).get()?.type
        precondition(found == (format == .zip ? .zip : .pdf), "\(url.path()) has another type")
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

// An archive with one entry that is stored without compression. Its checksum is zero, because
// FileType does not look at checksums.
extension LargeFile {
    private var name: Data { Data("photos.bin".utf8) }

    /// The fields that both headers of the entry have in common, from the version to the lengths.
    private var fields: Data {
        little(20, 2) + Data(count: 12) + little(size, 4) + little(size, 4) + little(name.count, 2)
            + little(0, 2)
    }

    /// The header before the content of the entry.
    private var zipStart: Data {
        Data([0x50, 0x4B, 0x03, 0x04]) + fields + name
    }

    /// The directory of the archive and its end record.
    private var zipEnd: Data {
        let directory =
            Data([0x50, 0x4B, 0x01, 0x02]) + little(20, 2) + fields + Data(count: 14) + name
        return directory + Data([0x50, 0x4B, 0x05, 0x06]) + little(0, 4) + little(1, 2)
            + little(1, 2) + little(directory.count, 4) + little(zipStart.count + size, 4)
            + little(0, 2)
    }

    private func little(_ value: Int, _ width: Int) -> Data {
        Data((0..<width).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
    }
}
