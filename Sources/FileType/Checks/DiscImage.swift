import Bytes

/// The offset of the first volume descriptor, which describes the disc.
///
/// The standard reserves the 32 KB before it for the system, so they can contain any data.
private let descriptorOffset = 32_768
/// The name of the standard, which comes after the first byte of the volume descriptor.
private let standardName: Signature = .text("CD001", at: 1)

/// The number of bytes at the start of a file that are necessary to recognize a disc image.
let discImagePrefixLength = descriptorOffset + standardName.length

/// Returns the type of a file that can be an ISO 9660 disc image.
func discImageType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: descriptorOffset, upTo: standardName.length) { descriptor in
        standardName.matches(descriptor) ? .iso : nil
    }
}
