import Bytes
import Foundation

/// The number of tags to read at most. Files from cameras have fewer than 100.
private let maximumTagCount = 512
/// The size of one tag in a directory, in bytes.
private let tagSize = 12

/// Returns the type of a little-endian TIFF file that can be a raw image from a camera.
///
/// The first directory of the file contains tags, which describe the image. A few of these tags
/// show which raw format it is. The directory can be anywhere in the file, even after the pixels.
func tiffType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.integer(UInt32.self, at: 4, order: .littleEndian)
        // On a 32-bit device, an offset can be larger than `Int.max`
        .map { directory in Int(clamping: directory) }
        .flatMap { directory in
            file.integer(UInt16.self, at: directory, order: .littleEndian).flatMap { count in
                file.decode(
                    at: directory + 2,
                    upTo: min(Int(count), maximumTagCount) * tagSize,
                    rawImageType(inTags:)
                )
            }
        }
}

/// Returns the raw format of an image, from the first tag in its directory that shows one.
private func rawImageType(inTags tags: RawSpan) -> FileTypeExtension? {
    // This is a loop because a closure cannot capture the span
    for offset in stride(from: 0, to: tags.byteCount, by: tagSize) {
        let tag = tags.integer(UInt16.self, at: offset, order: .littleEndian)
        if let type = tag.flatMap(rawImageType(ofTag:)) {
            return type
        }
    }
    return nil
}

/// Returns the raw format that a tag shows, or `nil` if the tag says nothing about the format.
private func rawImageType(ofTag tag: UInt16) -> FileTypeExtension? {
    switch tag {
        // PrintImageMatching, which Sony cameras write
        case 50_341: .arw
        // DNGVersion
        case 50_706: .dng
        default: nil
    }
}
