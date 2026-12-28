import Bytes

/// The size of the last part of an Apple disk image, in bytes.
private let trailerSize = 512
private let trailerSignature: Signature = "koly"

/// Returns the type of a file that can be an Apple disk image.
///
/// The start of the file is compressed data, which many other files also have. Only the end of the
/// file shows that it is a disk image.
func diskImageType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    guard file.size >= trailerSize else {
        return .success(nil)
    }
    return file.decode(at: file.size - trailerSize, upTo: trailerSignature.length) { trailer in
        trailerSignature.matches(trailer) ? .dmg : nil
    }
}
