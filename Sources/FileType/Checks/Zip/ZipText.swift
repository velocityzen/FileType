import Bytes
import FP
import FTZlib
import Foundation

/// The size of the largest text to read from an archive, in bytes.
///
/// The texts that this library reads usually have a few kilobytes.
private let maximumTextSize = 1_048_576

extension ZipEntry {
    /// Returns the content of the entry as text.
    ///
    /// - Parameter archive: The archive that contains the entry.
    /// - Returns: The text, or `nil` if the entry is damaged, too large, or not UTF-8 text.
    func text(in archive: ByteSection) -> Result<String?, ByteReaderError> {
        guard compressedSize <= maximumTextSize, uncompressedSize <= maximumTextSize else {
            return .success(nil)
        }
        return compressedBytes(in: archive)
            .flatMap { bytes in
                switch compressionMethod {
                    case 0: .success(bytes)
                    case 8: inflate(bytes, uncompressedSize: uncompressedSize)
                    default: .failure(.damaged)
                }
            }
            .map { $0.span.bytes.text(encoding: .utf8) }
            .ignoringDamage()
    }

    /// Returns the first bytes of the content, if the entry is not compressed.
    ///
    /// - Parameters:
    ///   - maxLength: The number of bytes to return at most.
    ///   - archive: The archive that contains the entry.
    /// - Returns: The bytes, or `nil` if the entry is compressed or damaged.
    func prefix(
        _ maxLength: Int,
        in archive: ByteSection
    ) -> Result<[UInt8]?, ByteReaderError> {
        guard compressionMethod == 0 else {
            return .success(nil)
        }
        return contentOffset(in: archive)
            .flatMap { archive.read(at: $0, upTo: min(maxLength, compressedSize)) }
            .map(Optional.some)
            .ignoringDamage()
    }

    /// Returns the content of the entry as the archive stores it.
    private func compressedBytes(in archive: ByteSection) -> Result<[UInt8], ByteReaderError> {
        contentOffset(in: archive).flatMap { archive.read(at: $0, count: compressedSize) }
    }

    /// Returns the offset of the content in the archive. The content comes after the local header.
    private func contentOffset(in archive: ByteSection) -> Result<Int, ByteReaderError> {
        archive.decode(at: localHeaderOffset, upTo: localHeaderSize, contentOffset(inLocalHeader:))
            .flatMap { .fromOptional($0, error: .damaged) }
            .map { localHeaderOffset + $0 }
    }
}

/// The size of a local header, in bytes, without the name of the entry.
private let localHeaderSize = 30

/// Returns the offset of the content from the start of its local header.
///
/// - Parameter header: The first bytes of the local header.
/// - Returns: The offset, or `nil` if the header is incomplete or has the wrong signature.
private func contentOffset(inLocalHeader header: RawSpan) -> Int? {
    guard header.integer(UInt32.self, at: 0, order: .littleEndian) == 0x0403_4B50,
        let nameLength = header.integer(UInt16.self, at: 26, order: .littleEndian),
        let extraLength = header.integer(UInt16.self, at: 28, order: .littleEndian)
    else {
        return nil
    }
    return localHeaderSize + Int(nameLength) + Int(extraLength)
}

/// Returns the original bytes of an entry that is compressed with the deflate method.
///
/// - Parameters:
///   - bytes: The compressed bytes, without a zlib header.
///   - uncompressedSize: The number of original bytes.
/// - Returns: The original bytes. If the compressed bytes are damaged or give more than
///   `uncompressedSize` bytes, the result is the failure ``ByteReaderError/damaged``.
private func inflate(
    _ bytes: [UInt8],
    uncompressedSize: Int
) -> Result<[UInt8], ByteReaderError> {
    guard uncompressedSize > 0 else {
        return .success([])
    }
    var stream = z_stream()
    // A negative number of window bits tells zlib that there is no header
    guard
        inflateInit2_(
            &stream,
            -MAX_WBITS,
            ZLIB_VERSION,
            Int32(MemoryLayout<z_stream>.size)
        ) == Z_OK
    else {
        return .failure(.damaged)
    }
    defer { inflateEnd(&stream) }

    var status = Z_OK
    let output = [UInt8](unsafeUninitializedCapacity: uncompressedSize) { output, count in
        status = bytes.withUnsafeBufferPointer { input in
            stream.next_in = UnsafeMutablePointer(mutating: input.baseAddress)
            stream.avail_in = uInt(input.count)
            stream.next_out = output.baseAddress
            stream.avail_out = uInt(uncompressedSize)
            return FTZlib.inflate(&stream, Z_FINISH)
        }
        count = Int(stream.total_out)
    }
    return status == Z_STREAM_END ? .success(output) : .failure(.damaged)
}
