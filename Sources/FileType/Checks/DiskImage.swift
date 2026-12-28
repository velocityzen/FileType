import Bytes

/// The size of the last part of an Apple disk image, in bytes.
private let trailerSize = 512
/// The name of the trailer, and its size after the version of the format.
private let trailerSignature: Signature = .all([
    "koly", .bytes([0x00, 0x00, 0x02, 0x00], at: 8),
])

extension Check {
    /// A test for Apple disk images.
    ///
    /// The start of the file is a part of the disk, often with compression. Many other files can
    /// start with the same bytes. Only the end of the file shows that it is a disk image.
    static let diskImageTrailer = Check(reads: .fullFile) { file in
        guard file.size >= trailerSize else {
            return .success(false)
        }
        return file.decode(at: file.size - trailerSize, upTo: trailerSignature.length) { trailer in
            trailerSignature.matches(trailer)
        }
    }
}
