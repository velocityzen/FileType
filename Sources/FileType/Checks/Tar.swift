import Bytes

/// The size of a file header in a tar archive, in bytes.
private let tarHeaderSize = 512
/// The part of the header that contains the checksum, as an octal number in text form.
private let checksumField = 148..<156

extension Check {
    /// A test for tar archives. The checksum in the first header of an archive is correct.
    static let tarChecksum = Check(reads: .prefix(tarHeaderSize)) { file in
        file.decode(at: 0, upTo: tarHeaderSize) { header in
            let expected = header.text(
                at: checksumField.lowerBound,
                count: checksumField.count,
                encoding: .isoLatin1
            )
            .flatMap { Int($0, radix: 8) }
            return header.byteCount == tarHeaderSize
                && expected == checksum(ofTarHeader: header)
        }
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
