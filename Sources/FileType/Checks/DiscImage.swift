import Bytes

/// The offset of the first description of a disc. The 32 KB before it belong to the computer that
/// starts from the disc, and they can have anything.
private let descriptionOffset = 32_768
/// The name of the standard, which follows the type of the description.
private let standardName: Signature = .text("CD001", at: 1)
/// The number of bytes at the start of a file that identify the image of a disc.
let discImagePrefix = descriptionOffset + standardName.length

/// Recognizes the image of a disc in the format ISO 9660.
func discImageFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: descriptionOffset, upTo: standardName.length) { description in
        standardName.matches(description) ? .iso : nil
    }
}
