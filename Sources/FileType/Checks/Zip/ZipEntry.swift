import Bytes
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
/// - Returns: The entries in the order of the directory. The result is
///   ``ByteReaderError/damaged`` if there is no directory, and
///   ``ByteReaderError/readLimitExceeded`` if it has too many entries.
func zipEntries(in archive: ByteSection) -> Result<[ZipEntry], ByteReaderError> {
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
    at offset: Int,
    in archive: ByteSection
) -> Result<(entry: ZipEntry, next: Int), ByteReaderError> {
    archive.decode(at: offset, upTo: ZipEntryHeader.byteCount, ZipEntryHeader.init)
        .flatMap { .fromOptional($0, error: .damaged) }
        .flatMap { header in
            let start = offset + ZipEntryHeader.byteCount
            return archive.section(at: start, count: header.nameLength)
                .flatMap { $0.decode(at: 0, upTo: $0.size, String.init(repairing:)) }
                .map { name in
                    let entry = ZipEntry(
                        name: name,
                        method: header.method,
                        compressedSize: header.compressedSize,
                        size: header.size,
                        headerOffset: header.headerOffset
                    )
                    return (entry, start + header.nameLength + header.restLength)
                }
        }
}

/// The part of an entry in the directory that has the same size in each entry.
private struct ZipEntryHeader {
    /// The number of bytes in the header.
    static let byteCount = 46

    let method: UInt16
    let compressedSize: Int
    let size: Int
    /// The number of bytes in the name, which follows the header.
    let nameLength: Int
    /// The number of bytes between the name and the next entry.
    let restLength: Int
    let headerOffset: Int

    /// Decodes the header, or returns `nil` if it is cut or has another signature.
    init?(_ bytes: RawSpan) {
        guard bytes.integer(UInt32.self, at: 0, order: .littleEndian) == 0x0201_4B50,
            let method = bytes.integer(UInt16.self, at: 10, order: .littleEndian),
            let compressedSize = bytes.integer(UInt32.self, at: 20, order: .littleEndian),
            let size = bytes.integer(UInt32.self, at: 24, order: .littleEndian),
            let nameLength = bytes.integer(UInt16.self, at: 28, order: .littleEndian),
            let extraLength = bytes.integer(UInt16.self, at: 30, order: .littleEndian),
            let commentLength = bytes.integer(UInt16.self, at: 32, order: .littleEndian),
            let headerOffset = bytes.integer(UInt32.self, at: 42, order: .littleEndian)
        else {
            return nil
        }
        self.method = method
        // On a device with 32 bits, these can be more than the largest `Int`
        self.compressedSize = Int(clamping: compressedSize)
        self.size = Int(clamping: size)
        self.nameLength = Int(nameLength)
        self.restLength = Int(extraLength) + Int(commentLength)
        self.headerOffset = Int(clamping: headerOffset)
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
private func zipDirectory(in archive: ByteSection) -> Result<ZipDirectory, ByteReaderError> {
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
        where end.integer(UInt32.self, at: offset, order: .littleEndian) == 0x0605_4B50 {
            if let commentLength = end.integer(UInt16.self, at: offset + 20, order: .littleEndian),
                offset + endRecordSize + Int(commentLength) == end.byteCount,
                let entryCount = end.integer(UInt16.self, at: offset + 10, order: .littleEndian),
                let directory = end.integer(UInt32.self, at: offset + 16, order: .littleEndian)
            {
                self.init(entryCount: Int(entryCount), offset: Int(clamping: directory))
                return
            }
        }
        return nil
    }
}
