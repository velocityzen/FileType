import BytesReader
import Foundation

/// One file in a ZIP archive, as the directory of the archive describes it.
struct ZipEntry: Equatable {
    let name: String
    /// The number of the method that made the bytes shorter.
    let method: UInt16
    /// The number of bytes in the archive.
    let compressedSize: Int
    /// The number of bytes in the original file.
    let size: Int
    /// The offset of the header in front of the bytes.
    let headerOffset: Int
}

/// The limit on the number of entries. An archive with more is a ZIP file without a closer look.
private let maximumEntryCount = 2_048

/// Reads the directory of a ZIP archive.
///
/// The directory is at the end of the file, and it has the names of all entries. So this does not
/// read the entries themselves.
///
/// - Returns: The entries in the order of the directory. The result is ``ReadError/damaged`` if
///   there is no directory, and ``ReadError/readLimitExceeded`` if it has too many entries.
func zipEntries(in archive: ByteSection) -> Result<[ZipEntry], ReadError> {
    zipDirectory(in: archive).flatMap { directory in
        guard directory.entryCount <= maximumEntryCount else {
            return .failure(.readLimitExceeded)
        }
        return unfold(from: (offset: directory.offset, left: directory.entryCount)) { state in
            state.left == 0
                ? .success(nil)
                : zipEntry(at: state.offset, in: archive).map { entry, next in
                    (value: entry, next: (offset: next, left: state.left - 1))
                }
        }
    }
}

/// Reads one entry of the directory, and returns it with the offset of the next one.
private func zipEntry(
    at offset: Int, in archive: ByteSection
) -> Result<(entry: ZipEntry, next: Int), ReadError> {
    let headerSize = 46
    return archive.read(at: offset, count: headerSize).flatMap { header in
        guard header.integer(UInt32.self, at: 0, .little) == 0x0201_4B50,
            let method = header.integer(UInt16.self, at: 10, .little),
            let compressedSize = header.integer(UInt32.self, at: 20, .little),
            let size = header.integer(UInt32.self, at: 24, .little),
            let nameLength = header.integer(UInt16.self, at: 28, .little),
            let extraLength = header.integer(UInt16.self, at: 30, .little),
            let commentLength = header.integer(UInt16.self, at: 32, .little),
            let headerOffset = header.integer(UInt32.self, at: 42, .little)
        else {
            return .failure(.damaged)
        }
        let end = offset + headerSize + Int(nameLength)
        return archive.read(at: offset + headerSize, count: Int(nameLength)).map { name in
            // On a device with 32 bits, these can be more than the largest `Int`
            let entry = ZipEntry(
                name: String(decoding: name, as: UTF8.self), method: method,
                compressedSize: Int(clamping: compressedSize), size: Int(clamping: size),
                headerOffset: Int(clamping: headerOffset))
            return (entry, end + Int(extraLength) + Int(commentLength))
        }
    }
}

// MARK: - The record at the end

/// The place of the directory in a ZIP archive.
private struct ZipDirectory {
    let entryCount: Int
    let offset: Int
}

/// The number of bytes in the record at the end of an archive, without its comment.
private let endRecordSize = 22
/// The number of bytes in the longest comment that can follow the record.
private let maximumCommentLength = 65_535

/// Finds the directory with the record at the end of the archive.
///
/// This reads the end of the file at most twice. A search for the record in memory costs no more
/// reads, also if the comment has many false signatures.
private func zipDirectory(in archive: ByteSection) -> Result<ZipDirectory, ReadError> {
    // Most archives have no comment, and then the record is the last part of the file
    [endRecordSize, endRecordSize + maximumCommentLength]
        .firstValue { count in
            archive.decode(at: max(0, archive.size - count), upTo: count, ZipDirectory.init(end:))
        }
        .flatMap { .fromOptional($0, error: .damaged) }
}

extension ZipDirectory {
    /// Finds the last record in the end of an archive.
    ///
    /// The comment of the archive can contain the signature of a record too. The length of the
    /// comment is part of the record, so only a record whose comment ends the file is a real one.
    fileprivate init?(end: RawSpan) {
        for offset in stride(from: end.byteCount - endRecordSize, through: 0, by: -1)
        where end.integer(UInt32.self, at: offset, .little) == 0x0605_4B50 {
            if let commentLength = end.integer(UInt16.self, at: offset + 20, .little),
                offset + endRecordSize + Int(commentLength) == end.byteCount,
                let entryCount = end.integer(UInt16.self, at: offset + 10, .little),
                let directory = end.integer(UInt32.self, at: offset + 16, .little)
            {
                self.init(entryCount: Int(entryCount), offset: Int(clamping: directory))
                return
            }
        }
        return nil
    }
}
