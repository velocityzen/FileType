import Bytes

extension ByteSection {
    /// Returns the part of the file after its ID3 header.
    ///
    /// The header has tags and often a cover image, so it can be long.
    ///
    /// - Returns: The part, or `nil` if the file does not start with a complete ID3 header.
    func contentAfterID3Header() -> Result<ByteSection?, ByteReaderError> {
        decode(at: 0, upTo: 10) { header in header.id3HeaderSize }
            .map { header in header.flatMap { $0 <= size ? $0 : nil } }
            .mapFound(section(from:))
    }
}

private let id3: Signature = "ID3"

extension RawSpan {
    /// The number of bytes in the ID3 header that starts here, or `nil` if there is none.
    fileprivate var id3HeaderSize: Int? {
        guard id3.matches(self), let size = integer(UInt32.self, at: 6, order: .bigEndian)
        else {
            return nil
        }
        // Each byte of the size has seven bits, so that no byte looks like the start of audio
        return 10 + [24, 16, 8, 0].reduce(0) { $0 << 7 | Int(size >> $1 & 0x7F) }
    }
}
