import Bytes

/// The largest number of ID3 headers and footers to skip.
///
/// Programs that write tags sometimes add a second header. A crafted file can have many more.
private let maximumID3PartCount = 16

extension ByteSection {
    /// Searches the content of an audio file after its ID3 headers, or any other file as it is.
    ///
    /// A header contains tags and often a cover image, so it can be long. The text or the image can
    /// look like the signature of another type. A file can have several headers, and a footer can
    /// follow each one.
    ///
    /// - Parameters:
    ///   - length: The number of bytes that the search needs, at most.
    ///   - search: A closure that gets the content and its first bytes.
    /// - Returns: The result of the closure, or a failure if the system cannot read the file.
    func searchAfterID3Headers<Found>(
        length: Int,
        _ search: (_ content: ByteSection, _ start: RawSpan) -> Result<Found, ByteReaderError>
    ) -> Result<Found, ByteReaderError> {
        searchAfterID3Parts(skipped: 0, length: length, search)
    }

    private func searchAfterID3Parts<Found>(
        skipped count: Int,
        length: Int,
        _ search: (_ content: ByteSection, _ start: RawSpan) -> Result<Found, ByteReaderError>
    ) -> Result<Found, ByteReaderError> {
        // One read is enough to look for a header and for the signatures
        decode(at: 0, upTo: max(length, id3PartHeaderSize)) { start in
            // A footer is only possible after a header
            guard count < maximumID3PartCount,
                let partSize = start.id3HeaderSize ?? (count > 0 ? start.id3FooterSize : nil),
                partSize <= size
            else {
                return search(self, start)
            }
            return section(from: partSize).flatMap { content in
                content.searchAfterID3Parts(skipped: count + 1, length: length, search)
            }
        }
        .flatMap(\.self)
    }
}

/// The number of bytes that a header has before its content. A footer has the same size.
private let id3PartHeaderSize = 10
private let id3Header: Signature = "ID3"
private let id3Footer: Signature = "3DI"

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
}
