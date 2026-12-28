import Foundation

/// A ZIP archive that a test creates from a list of entries.
package struct ZipArchive: Sendable {
    package var entries: [Entry]
    /// The comment at the end of the archive.
    package var comment: Data

    package init(_ entries: [Entry], comment: Data = Data()) {
        self.entries = entries
        self.comment = comment
    }

    /// A file in the archive.
    package struct Entry: Sendable {
        package var name: String
        /// The original content, which is not compressed.
        package var content: Data
        /// A Boolean value that indicates whether the archive stores the content with the deflate
        /// method.
        package var isDeflated: Bool

        package init(_ name: String, _ content: String = "", isDeflated: Bool = false) {
            self.init(name, Data(content.utf8), isDeflated: isDeflated)
        }

        package init(_ name: String, _ content: Data, isDeflated: Bool = false) {
            self.name = name
            self.content = content
            self.isDeflated = isDeflated
        }
    }
}

extension ZipArchive {
    /// The bytes of the archive. All checksums are zero, because FileType does not read them.
    package var bytes: Data {
        var start = Data()
        var directory = Data()
        for entry in entries {
            directory += [0x50, 0x4B, 0x01, 0x02, 20, 0] + entry.fields + Data(count: 10)
            directory += littleEndian(start.count, count: 4) + Data(entry.name.utf8)
            start += [0x50, 0x4B, 0x03, 0x04] + entry.fields + Data(entry.name.utf8)
            start += entry.storedContent
        }
        let end =
            [0x50, 0x4B, 0x05, 0x06, 0, 0, 0, 0] + littleEndian(entries.count, count: 2)
            + littleEndian(entries.count, count: 2) + littleEndian(directory.count, count: 4)
            + littleEndian(start.count, count: 4)
            + littleEndian(comment.count, count: 2)
        return start + directory + end + comment
    }
}

extension ZipArchive.Entry {
    /// The fields that both headers of an entry have, from the version to the lengths.
    fileprivate var fields: Data {
        littleEndian(20, count: 2) + littleEndian(0, count: 2)
            + littleEndian(isDeflated ? 8 : 0, count: 2) + Data(count: 8)
            + littleEndian(storedContent.count, count: 4) + littleEndian(content.count, count: 4)
            + littleEndian(name.utf8.count, count: 2) + littleEndian(0, count: 2)
    }

    /// The content as the archive stores it.
    ///
    /// The deflated form uses only blocks without compression, so it does not need a library.
    fileprivate var storedContent: Data {
        guard isDeflated else {
            return content
        }
        let blockSize = 65_535
        return stride(from: 0, to: max(1, content.count), by: blockSize).reduce(into: Data()) {
            let block = content.dropFirst($1).prefix(blockSize)
            let isLast = $1 + blockSize >= content.count
            $0 +=
                [isLast ? 1 : 0] + littleEndian(block.count, count: 2)
                + littleEndian(~block.count, count: 2) + block
        }
    }
}

/// Returns the given number of bytes of a value, with the least significant byte first.
private func littleEndian(_ value: Int, count: Int) -> Data {
    Data((0..<count).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
}
