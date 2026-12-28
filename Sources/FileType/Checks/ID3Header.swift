import Bytes

/// The largest number of ID3 headers and footers to skip.
///
/// Programs that write tags sometimes add a second header. A crafted file can have many more.
private let maximumID3PartCount = 16

extension ByteSection {
    /// Returns the content of an audio file after its ID3 headers.
    ///
    /// A header contains tags and often a cover image, so it can be long. A file can have several
    /// headers, and a footer can follow each one.
    ///
    /// - Returns: The content, or `nil` if the file does not start with a complete ID3 header.
    func contentAfterID3Headers() -> Result<ByteSection?, ByteReaderError> {
        contentAfterID3Part(remaining: maximumID3PartCount) { $0.id3HeaderSize }
    }

    /// Skips one header or footer, and then all headers and footers that follow it.
    private func contentAfterID3Part(
        remaining count: Int,
        size partSize: (RawSpan) -> Int?
    ) -> Result<ByteSection?, ByteReaderError> {
        decode(at: 0, upTo: id3PartHeaderSize) { start in partSize(start) }
            .map { part in part.flatMap { count > 0 && $0 <= size ? $0 : nil } }
            .mapFound(section(from:))
            .flatMapFound { content in
                // A footer is only possible after a header
                content.contentAfterID3Part(remaining: count - 1) {
                    $0.id3HeaderSize ?? $0.id3FooterSize
                }
                .map { $0 ?? content }
            }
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
