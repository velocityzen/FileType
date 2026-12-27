import BytesReader
import Foundation

/// The number of bytes in the header of one file in a tar archive.
let tarHeaderSize = 512
/// The part of the header that has the checksum, as an octal number.
private let checksumField = 148..<156

/// Recognizes a tar archive by the checksum of its first header.
func tarFormat(_ file: ByteSection) -> Result<Format?, ReadError> {
    file.read(at: 0, count: tarHeaderSize).map { header in
        header.bytes(at: checksumField.lowerBound, count: checksumField.count)?
            .text(.latin1)
            .flatMap { Int($0, radix: 8) }
            .flatMap { $0 == checksum(ofTarHeader: header) ? .tar : nil }
    }
}

/// Adds the bytes of a header. The field for the checksum itself counts as spaces.
private func checksum(ofTarHeader header: Data) -> Int {
    header.withUnsafeBytes { bytes in
        bytes.indices.reduce(0) { sum, index in
            sum + (checksumField.contains(index) ? 0x20 : Int(bytes[index]))
        }
    }
}
