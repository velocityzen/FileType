import Bytes
import FP

/// The number of bytes at the start of a file to search for the document type.
let matroskaHeaderSize = 4_096

/// The largest number of elements to read in each part of a Matroska file.
///
/// Usual files have fewer than 50. A crafted file can have many more.
private let maximumElementCount = 256

/// The names of the elements that lead to the kind of a track.
private enum MatroskaElement {
    /// The element that contains everything after the header.
    static let segment = ChunkName(code: 0x1853_8067)
    /// The list of the tracks.
    static let tracks = ChunkName(code: 0x1654_AE6B)
    /// One track in the list.
    static let trackEntry = ChunkName(code: 0xAE)
    /// The kind of the track, which is a number.
    static let trackType = ChunkName(code: 0x83)
}

/// The values of the element TrackType that decide the type of a file.
private enum MatroskaTrackKind {
    static let video = 1
    static let audio = 2
}

/// Returns the type `webm`, or `nil` if the file is not a WebM file.
///
/// Matroska and WebM files start with the same bytes. The document type in the header shows the
/// difference.
func webMType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    documentType(of: file).map { $0 == "webm" ? .webm : nil }
}

/// Returns the type of a Matroska file, which can be audio or video.
///
/// A file is audio if it has an audio track and no video track. All other files have the type
/// `mkv`, for example a file with only subtitles, or a file with damaged tracks.
func matroskaType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    documentType(of: file).flatMapFound { type in
        // The first four letters of `matroska`
        guard type == "matr" else {
            return .success(nil)
        }
        return trackKinds(of: file).ignoringDamage().map { kinds in
            guard let kinds, !kinds.contains(MatroskaTrackKind.video) else {
                return .mkv
            }
            return kinds.contains(MatroskaTrackKind.audio) ? .mka : .mkv
        }
    }
}

/// Returns the first four letters of the document type in the header, or `nil` if there is none.
private func documentType(of file: ByteSection) -> Result<ChunkName?, ByteReaderError> {
    file.section(at: 0, count: min(matroskaHeaderSize, file.size)).flatMap { header in
        // The element starts with two bytes for its name and one byte for its size
        header.firstOffset(of: [0x42, 0x82]).flatMapFound { element in
            header.decode(at: element + 3, upTo: 4) { text in text.name(at: 0) }
        }
    }
}

/// Returns the kinds of the tracks in a Matroska file, or `nil` if there is no list of tracks.
///
/// The list usually comes before the audio and the video, but it can be anywhere in the file.
private func trackKinds(of file: ByteSection) -> Result<[Int?]?, ByteReaderError> {
    // A file can end early, but the list of the tracks must be complete
    file.element(MatroskaElement.segment, canEndEarly: true)
        .flatMapFound { segment in segment.element(MatroskaElement.tracks) }
        .flatMapFound { tracks in
            tracks.elements()
                .flatMap { elements in
                    elements.filter { $0.name == MatroskaElement.trackEntry }
                        .traverse { trackKind(of: $0.content) }
                }
                .map(Optional.some)
        }
}

/// Returns the kind of a track, or `nil` if the track does not have one.
private func trackKind(of track: ByteSection) -> Result<Int?, ByteReaderError> {
    track.element(MatroskaElement.trackType).flatMapFound { kind in
        kind.decode(at: 0, upTo: 8) { number in
            number.integer(at: 0, count: number.byteCount, order: .bigEndian)
        }
    }
}

extension ByteSection {
    /// Returns the content of the first element with a name, or `nil` if there is none.
    fileprivate func element(
        _ name: ChunkName,
        canEndEarly: Bool = false
    ) -> Result<ByteSection?, ByteReaderError> {
        elements(canEndEarly: canEndEarly) { $0.name == name }
            .map { elements in elements.last.flatMap { $0.name == name ? $0.content : nil } }
    }

    /// Returns the elements in this part of a Matroska file, up to the limit.
    fileprivate func elements(
        canEndEarly: Bool = false,
        until isLast: (Chunk) -> Bool = { _ in false }
    ) -> Result<[Chunk], ByteReaderError> {
        var count = 0
        return chunks(layout: .ebml, canEndEarly: canEndEarly) { element in
            count += 1
            return count == maximumElementCount || isLast(element)
        }
    }
}
