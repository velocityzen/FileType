import BytesReader
import Foundation

/// The limit on the number of tags to look at. Files from cameras have fewer than 100.
private let maximumTagCount = 512
/// The number of bytes in one tag of a directory.
private let tagSize = 12

/// Finds the camera format of a little-endian TIFF file from the tags in its first directory.
///
/// The directory can be anywhere, also after the pixels.
func tiffFormat(_ file: ByteSection) -> Result<Format?, ReadError> {
    file.integer(UInt32.self, at: 4, .little)
        // On a device with 32 bits, an offset can be more than the largest `Int`
        .map { directory in Int(clamping: directory) }
        .flatMap { directory in
            file.integer(UInt16.self, at: directory, .little).flatMap { count in
                file.read(
                    at: directory + 2, upTo: min(Int(count), maximumTagCount) * tagSize)
            }
        }
        .map { tags in
            stride(from: 0, to: tags.count, by: tagSize).lazy
                .compactMap { tags.integer(UInt16.self, at: $0, .little).flatMap(cameraFormat) }
                .first
        }
}

/// Returns the format that a tag belongs to, or `nil` if any TIFF file can have it.
private func cameraFormat(ofTag tag: UInt16) -> Format? {
    switch tag {
        case 50_341: .arw
        case 50_706: .dng
        default: nil
    }
}
