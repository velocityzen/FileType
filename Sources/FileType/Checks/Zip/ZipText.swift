import Bytes
import FTZlib
import Foundation

/// The limit on the size of a text in an archive, in bytes. The texts that this library reads have
/// a few kilobytes.
private let maximumTextSize = 1_048_576

extension ZipEntry {
    /// Reads the entry as text.
    ///
    /// - Returns: The text, or `nil` if the entry is damaged, too large, or not text in UTF-8.
    func text(in archive: ByteSection) -> Result<String?, ByteReaderError> {
        guard compressedSize <= maximumTextSize, size <= maximumTextSize else {
            return .success(nil)
        }
        return compressedBytes(in: archive)
            .flatMap { bytes in
                switch method {
                    case 0: .success(bytes)
                    case 8: inflate(bytes, size: size)
                    default: .failure(.damaged)
                }
            }
            .map { $0.span.bytes.text(encoding: .utf8) }
            .ignoringDamage()
    }

    /// Reads the first bytes of the entry.
    ///
    /// - Returns: The bytes, or `nil` if the entry is damaged or compressed.
    func start(upTo count: Int, in archive: ByteSection) -> Result<[UInt8]?, ByteReaderError> {
        guard method == 0 else {
            return .success(nil)
        }
        return contentOffset(in: archive)
            .flatMap { archive.read(at: $0, upTo: min(count, compressedSize)) }
            .map(Optional.some)
            .ignoringDamage()
    }

    /// Reads the bytes of the entry as the archive has them.
    private func compressedBytes(in archive: ByteSection) -> Result<[UInt8], ByteReaderError> {
        contentOffset(in: archive).flatMap { archive.read(at: $0, count: compressedSize) }
    }

    /// Finds the content of the entry, which follows a second header.
    private func contentOffset(in archive: ByteSection) -> Result<Int, ByteReaderError> {
        archive.decode(at: headerOffset, upTo: localHeaderSize, contentOffset(inLocalHeader:))
            .flatMap { .fromOptional($0, error: .damaged) }
            .map { headerOffset + $0 }
    }
}

/// The number of bytes in the header in front of an entry, without the name.
private let localHeaderSize = 30

/// Returns the number of bytes between the start of a header and the content of the entry, or
/// `nil` if the header is cut or has another signature.
private func contentOffset(inLocalHeader header: RawSpan) -> Int? {
    guard header.integer(UInt32.self, at: 0, order: .littleEndian) == 0x0403_4B50,
        let nameLength = header.integer(UInt16.self, at: 26, order: .littleEndian),
        let extraLength = header.integer(UInt16.self, at: 28, order: .littleEndian)
    else {
        return nil
    }
    return localHeaderSize + Int(nameLength) + Int(extraLength)
}

/// Restores the original bytes of a compressed entry.
///
/// - Parameters:
///   - bytes: The compressed bytes, without the header of a zlib stream.
///   - size: The number of original bytes. If there are more, the result is a failure.
private func inflate(_ bytes: [UInt8], size: Int) -> Result<[UInt8], ByteReaderError> {
    guard size > 0 else {
        return .success([])
    }
    var stream = z_stream()
    // A negative number of bits means that there is no zlib header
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
    let output = [UInt8](unsafeUninitializedCapacity: size) { output, count in
        status = bytes.withUnsafeBufferPointer { input in
            stream.next_in = UnsafeMutablePointer(mutating: input.baseAddress)
            stream.avail_in = uInt(input.count)
            stream.next_out = output.baseAddress
            stream.avail_out = uInt(size)
            return FTZlib.inflate(&stream, Z_FINISH)
        }
        count = Int(stream.total_out)
    }
    return status == Z_STREAM_END ? .success(output) : .failure(.damaged)
}
