import Bytes
import Foundation

/// A file in a ZIP archive, as the directory at the end of the archive describes it.
struct ZipEntry: Equatable {
    /// The path of the file in the archive, such as `META-INF/MANIFEST.MF`.
    let name: String
    /// The code of the compression method. The most common ones are 0 (stored) and 8 (deflate).
    let compressionMethod: UInt16
    /// The size of the content in the archive, in bytes.
    let compressedSize: Int
    /// The size of the original file, in bytes.
    let uncompressedSize: Int
    /// The offset of the local header, which comes before the content of the entry.
    let localHeaderOffset: Int
}

/// The largest number of entries to read. The type of an archive with more entries is `zip`.
private let maximumEntryCount = 2_048

/// Returns the entries of a ZIP archive.
///
/// This function reads only the directory at the end of the archive, which lists all entries. It
/// does not read the content of the entries.
///
/// - Parameter archive: The archive to read.
/// - Returns: The entries, in the order of the directory. If the archive has no directory, the
///   result is the failure ``ByteReaderError/damaged``. If the archive has too many entries, the
///   result is the failure ``ByteReaderError/readLimitExceeded``.
func zipEntries(in archive: ByteSection) -> Result<[ZipEntry], ByteReaderError> {
    zipDirectory(in: archive).flatMap { directory in
        guard directory.entryCount <= maximumEntryCount else {
            return .failure(.readLimitExceeded)
        }
        return unfold(from: (offset: directory.offset, remaining: directory.entryCount)) { state in
            state.remaining == 0
                ? .success(nil)
                : zipEntry(at: state.offset, in: archive).map { entry, next in
                    (value: entry, next: (offset: next, remaining: state.remaining - 1))
                }
        }
    }
}

/// Returns the entry at an offset in the directory, and the offset of the next entry.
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
                        compressionMethod: header.compressionMethod,
                        compressedSize: header.compressedSize,
                        uncompressedSize: header.uncompressedSize,
                        localHeaderOffset: header.localHeaderOffset
                    )
                    return (entry, start + header.nameLength + header.trailingLength)
                }
        }
}

/// The header of an entry in the directory. The name of the entry comes after it.
private struct ZipEntryHeader {
    /// The size of the header, in bytes.
    static let byteCount = 46

    let compressionMethod: UInt16
    let compressedSize: Int
    let uncompressedSize: Int
    /// The size of the name, in bytes.
    let nameLength: Int
    /// The number of bytes between the name and the next entry.
    let trailingLength: Int
    let localHeaderOffset: Int

    /// Creates a header from its bytes, or returns `nil` if it is incomplete or has the wrong
    /// signature.
    init?(_ bytes: RawSpan) {
        guard bytes.integer(UInt32.self, at: 0, order: .littleEndian) == 0x0201_4B50,
            let compressionMethod = bytes.integer(UInt16.self, at: 10, order: .littleEndian),
            let compressedSize = bytes.integer(UInt32.self, at: 20, order: .littleEndian),
            let uncompressedSize = bytes.integer(UInt32.self, at: 24, order: .littleEndian),
            let nameLength = bytes.integer(UInt16.self, at: 28, order: .littleEndian),
            let extraLength = bytes.integer(UInt16.self, at: 30, order: .littleEndian),
            let commentLength = bytes.integer(UInt16.self, at: 32, order: .littleEndian),
            let localHeaderOffset = bytes.integer(UInt32.self, at: 42, order: .littleEndian)
        else {
            return nil
        }
        self.compressionMethod = compressionMethod
        // On a 32-bit device, these values can be larger than `Int.max`
        self.compressedSize = Int(clamping: compressedSize)
        self.uncompressedSize = Int(clamping: uncompressedSize)
        self.nameLength = Int(nameLength)
        self.trailingLength = Int(extraLength) + Int(commentLength)
        self.localHeaderOffset = Int(clamping: localHeaderOffset)
    }
}

// MARK: - End record

/// The location of the directory in a ZIP archive.
private struct ZipDirectory {
    let entryCount: Int
    let offset: Int
}

/// The size of the record at the end of an archive, in bytes, without its comment.
private let endRecordSize = 22
/// The size of the longest comment that can come after the record, in bytes.
private let maximumCommentLength = 65_535

/// Returns the location of the directory, from the record at the end of an archive.
///
/// This function reads the end of the file one or two times, and then searches for the record in
/// memory. So a comment that contains many false signatures does not cause more reads.
private func zipDirectory(in archive: ByteSection) -> Result<ZipDirectory, ByteReaderError> {
    // Most archives have no comment, so the first read is only for the record
    [endRecordSize, endRecordSize + maximumCommentLength]
        .firstValue { count in
            archive.decode(at: max(0, archive.size - count), upTo: count, ZipDirectory.init(end:))
        }
        .flatMap { .fromOptional($0, error: .damaged) }
}

extension ZipDirectory {
    /// Creates a location from the last bytes of an archive, or returns `nil` if they contain no
    /// record.
    ///
    /// The comment of an archive can also contain the signature of a record. A real record has the
    /// length of the comment, and the comment ends exactly at the end of the file.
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
