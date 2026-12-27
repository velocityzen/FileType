import BytesReader
import FTZlib
import Foundation

/// The limit on the size of a text in an archive, in bytes. The texts that this library reads have
/// a few kilobytes.
private let maximumTextSize = 1_048_576

extension ZipEntry {
    /// Reads the entry as text.
    ///
    /// - Returns: The text, or `nil` if the entry is damaged, too large, or not text in UTF-8.
    func text(in archive: ByteSection) -> Result<String?, ReadError> {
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
            .map { $0.text(.utf8) }
            .ignoringDamage()
    }

    /// Reads the bytes of the entry as the archive has them.
    private func compressedBytes(in archive: ByteSection) -> Result<Data, ReadError> {
        let headerSize = 30
        return archive.read(at: headerOffset, count: headerSize).flatMap { header in
            guard header.integer(UInt32.self, at: 0, .little) == 0x0403_4B50,
                let nameLength = header.integer(UInt16.self, at: 26, .little),
                let extraLength = header.integer(UInt16.self, at: 28, .little)
            else {
                return .failure(.damaged)
            }
            return archive.read(
                at: headerOffset + headerSize + Int(nameLength) + Int(extraLength),
                count: compressedSize)
        }
    }
}

/// Restores the original bytes of a compressed entry.
///
/// - Parameters:
///   - bytes: The compressed bytes, without the header of a zlib stream.
///   - size: The number of original bytes. If there are more, the result is a failure.
private func inflate(_ bytes: Data, size: Int) -> Result<Data, ReadError> {
    guard size > 0 else {
        return .success(Data())
    }
    var stream = z_stream()
    // A negative number of bits means that there is no zlib header
    guard
        inflateInit2_(
            &stream, -MAX_WBITS, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK
    else {
        return .failure(.damaged)
    }
    defer { inflateEnd(&stream) }

    var output = Data(count: size)
    let status = bytes.withUnsafeBytes { input in
        output.withUnsafeMutableBytes { output in
            stream.next_in = UnsafeMutablePointer(
                mutating: input.bindMemory(to: Bytef.self).baseAddress)
            stream.avail_in = uInt(input.count)
            stream.next_out = output.bindMemory(to: Bytef.self).baseAddress
            stream.avail_out = uInt(output.count)
            return FTZlib.inflate(&stream, Z_FINISH)
        }
    }
    return status == Z_STREAM_END
        ? .success(output.prefix(Int(stream.total_out))) : .failure(.damaged)
}
