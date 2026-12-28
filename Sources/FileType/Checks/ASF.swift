import Bytes

/// The largest number of objects to read in the header of an ASF file.
///
/// Usual files have about 10. A crafted file can have many more.
private let maximumASFObjectCount = 512
/// The offset of the first object in the header.
private let firstASFObjectOffset = 30
/// The number of bytes before the content of an object: its identifier and its size.
private let asfObjectHeaderSize = 24

/// The identifier of the object that describes one stream.
private let streamProperties: Signature = [
    0x91, 0x07, 0xDC, 0xB7, 0xB7, 0xA9, 0xCF, 0x11, 0x8E, 0xE6, 0x00, 0xC0, 0x0C, 0x20, 0x53, 0x65,
]

/// The identifiers of the kinds of streams. They are at the start of the content of the object.
private let audioStream = Signature.bytes(
    [
        0x40, 0x9E, 0x69, 0xF8, 0x4D, 0x5B, 0xCF, 0x11, 0xA8, 0xFD, 0x00, 0x80, 0x5F, 0x5C, 0x44,
        0x2B,
    ],
    at: asfObjectHeaderSize
)
private let videoStream = Signature.bytes(
    [
        0xC0, 0xEF, 0x19, 0xBC, 0x4D, 0x5B, 0xCF, 0x11, 0xA8, 0xFD, 0x00, 0x80, 0x5F, 0x5C, 0x44,
        0x2B,
    ],
    at: asfObjectHeaderSize
)

/// Returns the type of an ASF file, which can be WMA audio or WMV video.
///
/// The header is a list of objects. Some of them describe the streams of the file. A file with a
/// video stream is a video, also if an audio stream comes first. If the header is damaged, the
/// streams before the damage decide. The result is `nil` if there is no audio and no video.
func asfType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    unfold(from: ASFPlace(index: 0, offset: firstASFObjectOffset), until: { $0 == .wmv }) {
        asfStreamType(in: file, at: $0)
    }
    .map { types in types.contains(.wmv) ? .wmv : types.contains(.wma) ? .wma : nil }
}

/// The place of an object in the header of an ASF file.
private struct ASFPlace {
    /// The number of objects before this one.
    let index: Int
    /// The offset of the object in the file.
    let offset: Int
}

/// Returns the type that the object at a place shows, and the place of the next object.
///
/// - Returns: The type is `nil` if the object does not describe an audio or video stream. The
///   result is `nil` if there are no more objects to read.
private func asfStreamType(
    in file: ByteSection,
    at place: ASFPlace
) -> Result<(value: FileTypeExtension?, next: ASFPlace)?, ByteReaderError> {
    guard place.index < maximumASFObjectCount else {
        return .success(nil)
    }
    return file.decode(at: place.offset, upTo: videoStream.length) { start in
        guard let size = start.integer(UInt64.self, at: 16, order: .littleEndian),
            size >= asfObjectHeaderSize
        else {
            return nil
        }
        // A damaged size can be larger than the rest of the file. The next step then stops.
        let rest = file.size - place.offset
        let next = place.offset + (size < rest ? Int(size) : rest)
        return (
            value: streamType(ofObject: start),
            next: ASFPlace(index: place.index + 1, offset: next)
        )
    }
    .ignoringDamage()
}

/// Returns the type for the stream that an object describes, or `nil` if it does not describe an
/// audio or video stream.
private func streamType(ofObject start: RawSpan) -> FileTypeExtension? {
    guard streamProperties.matches(start) else {
        return nil
    }
    return videoStream.matches(start) ? .wmv : audioStream.matches(start) ? .wma : nil
}
