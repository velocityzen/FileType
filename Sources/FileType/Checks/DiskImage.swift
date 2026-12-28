import Bytes

/// The size of the last part of an Apple disk image, in bytes.
private let trailerSize = 512
private let trailerSignature: Signature = "koly"

extension Check {
    /// A test for Apple disk images.
    ///
    /// The start of the file is compressed data, which many other files also have. Only the end of
    /// the file shows that it is a disk image.
    static let diskImageTrailer = Check(reads: .fullFile) { file in
        guard file.size >= trailerSize else {
            return .success(false)
        }
        return file.decode(at: file.size - trailerSize, upTo: trailerSignature.length) { trailer in
            trailerSignature.matches(trailer)
        }
    }
}
