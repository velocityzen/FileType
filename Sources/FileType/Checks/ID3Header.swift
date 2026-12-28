import Bytes

/// The largest number of ID3 headers and footers to skip.
///
/// Programs that write tags sometimes add a second header. A crafted file can have many more.
private let maximumID3PartCount = 16

/// The place where the content of a file starts, in relation to its ID3 headers.
enum ID3ContentPlace {
    /// The content starts at the start of the file, or after a header with a wrong size.
    ///
    /// If the size of a header is wrong, the content can start inside the header, and the image in
    /// it can look like audio.
    case start
    /// The content follows a header with a valid size. Audio can then start late, after some extra
    /// bytes.
    case afterHeader
    /// The rest of the file is a header that ends too early, so there is no content.
    case insideHeader
}

/// A function that searches the content of a file after its ID3 headers.
typealias ID3ContentSearch<Found> = (
    _ content: ByteSection, _ start: RawSpan, _ place: ID3ContentPlace
) -> Result<Found, ByteReaderError>

extension ByteSection {
    /// Searches the content of an audio file after its ID3 headers, or any other file as it is.
    ///
    /// A header contains tags and often a cover image, so it can be long. The text or the image can
    /// look like the signature of another type. A file can have several headers, and a footer can
    /// follow each one.
    ///
    /// - Parameters:
    ///   - length: The number of bytes that the search needs, at most.
    ///   - isComplete: A Boolean value that indicates whether the section is a whole file. In the
    ///     first part of a file, a header that ends too early shows no damage. The place of the
    ///     content is then never ``ID3ContentPlace/insideHeader``.
    ///   - search: A closure that gets the content, its first bytes and its place.
    /// - Returns: The result of the closure, or a failure if the system cannot read the file.
    func searchAfterID3Headers<Found>(
        length: Int,
        isComplete: Bool,
        _ search: ID3ContentSearch<Found>
    ) -> Result<Found, ByteReaderError> {
        searchAfterID3Parts(
            skipped: 0,
            place: .start,
            length: length,
            isComplete: isComplete,
            search
        )
    }

    private func searchAfterID3Parts<Found>(
        skipped count: Int,
        place: ID3ContentPlace,
        length: Int,
        isComplete: Bool,
        _ search: ID3ContentSearch<Found>
    ) -> Result<Found, ByteReaderError> {
        // One read is enough to look for a header and for the signatures
        decode(at: 0, upTo: max(length, id3PartHeaderSize)) { start in
            // A footer is only possible after a header
            guard count < maximumID3PartCount,
                let partSize = start.id3HeaderSize ?? (count > 0 ? start.id3FooterSize : nil),
                partSize <= size
            else {
                if isComplete, start.hasValidID3Header, let headerSize = start.id3HeaderSize,
                    headerSize > size
                {
                    return search(self, start, .insideHeader)
                }
                // Any other header that this function does not skip is a part of the content
                return search(self, start, id3Header.matches(start) ? .start : place)
            }
            let nextPlace = start.hasValidID3Size ? ID3ContentPlace.afterHeader : .start
            return section(from: partSize).flatMap { content in
                content.searchAfterID3Parts(
                    skipped: count + 1,
                    place: nextPlace,
                    length: length,
                    isComplete: isComplete,
                    search
                )
            }
        }
        .flatMap(\.self)
    }
}

/// The number of bytes that a header has before its content. A footer has the same size.
private let id3PartHeaderSize = 10
private let id3Header: Signature = "ID3"
private let id3Footer: Signature = "3DI"

/// The pattern that the standard gives to find a header. A text that starts with the same letters
/// does not have it.
private let validID3Header: Signature = .all([
    id3Header,
    // The version and its revision
    .byte(2...4, at: 3),
    .byte(0...0xFE, at: 4),
    // The size, which uses only seven bits in each byte
    .byte(0...0x7F, at: 6),
    .byte(0...0x7F, at: 7),
    .byte(0...0x7F, at: 8),
    .byte(0...0x7F, at: 9),
])

extension RawSpan {
    /// The size of the ID3 footer at the start of the span, or `nil` if there is none.
    fileprivate var id3FooterSize: Int? {
        id3Footer.matches(self) ? id3PartHeaderSize : nil
    }

    /// The size of the ID3 header at the start of the span, or `nil` if there is none.
    fileprivate var id3HeaderSize: Int? {
        // The version is a small number, but a text or the name of a file can go on with a letter
        guard id3Header.matches(self), let version = integer(UInt8.self, at: 3, order: .bigEndian),
            (1..<0x20).contains(version), let size = integer(UInt32.self, at: 6, order: .bigEndian)
        else {
            return nil
        }
        // Each byte of the size uses only seven bits, so no byte looks like the start of audio
        return id3PartHeaderSize + [24, 16, 8, 0].reduce(0) { $0 << 7 | Int(size >> $1 & 0x7F) }
    }

    /// A Boolean value that indicates whether the span starts with a valid ID3 header.
    fileprivate var hasValidID3Header: Bool {
        validID3Header.matches(self)
    }

    /// A Boolean value that indicates whether the size in an ID3 header or footer is valid.
    ///
    /// The highest bit of each byte is always zero. If it is not, a program wrote a usual number, and
    /// ``id3HeaderSize`` is too small.
    fileprivate var hasValidID3Size: Bool {
        integer(UInt32.self, at: 6, order: .bigEndian).map { $0 & 0x8080_8080 == 0 } ?? false
    }
}
