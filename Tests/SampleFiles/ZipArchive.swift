import Foundation

/// A ZIP archive that a test makes.
package struct ZipArchive: Sendable {
    package var entries: [Entry]
    package var comment: Data

    package init(_ entries: [Entry], comment: Data = Data()) {
        self.entries = entries
        self.comment = comment
    }

    package struct Entry: Sendable {
        package var name: String
        package var content: Data
        /// Whether the content is in the format of the method "deflate".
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
    /// The bytes of the archive. The checksums are zero, because FileType does not look at them.
    package var bytes: Data {
        var start = Data()
        var directory = Data()
        for entry in entries {
            directory += [0x50, 0x4B, 0x01, 0x02, 20, 0] + entry.fields + Data(count: 10)
            directory += little(start.count, 4) + Data(entry.name.utf8)
            start += [0x50, 0x4B, 0x03, 0x04] + entry.fields + Data(entry.name.utf8)
            start += entry.storedContent
        }
        let end =
            [0x50, 0x4B, 0x05, 0x06, 0, 0, 0, 0] + little(entries.count, 2)
            + little(entries.count, 2) + little(directory.count, 4) + little(start.count, 4)
            + little(comment.count, 2)
        return start + directory + end + comment
    }
}

extension ZipArchive.Entry {
    /// The fields that both headers of an entry have, from the version to the lengths.
    fileprivate var fields: Data {
        little(20, 2) + little(0, 2) + little(isDeflated ? 8 : 0, 2) + Data(count: 8)
            + little(storedContent.count, 4) + little(content.count, 4)
            + little(name.utf8.count, 2) + little(0, 2)
    }

    /// The content as it is in the archive. The deflated form has blocks that are not compressed,
    /// so a test does not need a library to make it.
    fileprivate var storedContent: Data {
        guard isDeflated else {
            return content
        }
        let blockSize = 65_535
        return stride(from: 0, to: max(1, content.count), by: blockSize).reduce(into: Data()) {
            let block = content.dropFirst($1).prefix(blockSize)
            let isLast = $1 + blockSize >= content.count
            $0 += [isLast ? 1 : 0] + little(block.count, 2) + little(~block.count, 2) + block
        }
    }
}

/// Returns the lowest bytes of a number, and starts with the least significant one.
private func little(_ value: Int, _ width: Int) -> Data {
    Data((0..<width).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
}
