import Bytes

/// The size of a file header in a tar archive, in bytes.
let tarHeaderSize = 512
/// The part of the header that contains the checksum, as an octal number in text form.
private let checksumField = 148..<156

/// Returns the type of a file that can be a tar archive.
///
/// The file is a tar archive if the checksum in its first header is correct.
func tarType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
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

/// Returns the checksum of a tar header, which is the sum of its bytes.
///
/// The bytes of the checksum field itself count as spaces.
private func checksum(ofTarHeader header: RawSpan) -> Int {
    header.withUnsafeBytes { bytes in
        bytes.indices.reduce(0) { sum, index in
            sum + (checksumField.contains(index) ? 0x20 : Int(bytes[index]))
        }
    }
}
