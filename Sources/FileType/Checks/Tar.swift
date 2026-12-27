import Bytes

/// The number of bytes in the header of one file in a tar archive.
let tarHeaderSize = 512
/// The part of the header that has the checksum, as an octal number.
private let checksumField = 148..<156

/// Recognizes a tar archive by the checksum of its first header.
func tarFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: 0, upTo: tarHeaderSize) { header in
        let expected = header.text(
            at: checksumField.lowerBound,
            count: checksumField.count,
            encoding: .isoLatin1
        )
        guard header.byteCount == tarHeaderSize, let expected,
            Int(expected, radix: 8) == checksum(ofTarHeader: header)
        else {
            return nil
        }
        return .tar
    }
}

/// Adds the bytes of a header. The field for the checksum itself counts as spaces.
private func checksum(ofTarHeader header: RawSpan) -> Int {
    header.withUnsafeBytes { bytes in
        bytes.indices.reduce(0) { sum, index in
            sum + (checksumField.contains(index) ? 0x20 : Int(bytes[index]))
        }
    }
}
