import BytesReader
import Foundation

/// The number of bytes at the start of a text file that decide about its format.
let manifestStartSize = 16_384

/// Recognizes the manifest of a video stream: HLS, MPEG-DASH or Smooth Streaming.
///
/// The start of the file decides. A character that is cut at the end of the start is not an error,
/// and a character that is not valid is not an error either.
func manifestFormat(_ file: ByteSection) -> Result<Format?, ReadError> {
    file.read(at: 0, upTo: manifestStartSize).map { start in
        let text = String(startOfTextFile: start).drop(while: \.isWhitespace)
        if text.prefix(7).uppercased() == "#EXTM3U" {
            // Other playlists start with the same line, but do not have the tags for streams
            return text.uppercased().contains("#EXT-X-") ? .m3u : nil
        }
        return switch rootElement(of: text) {
            case "MPD": .mpd
            case "SmoothStreamingMedia": .ism
            default: nil
        }
    }
}

extension String {
    /// Decodes the start of a text file. The mark at the start of the file gives the encoding, and
    /// a file without a mark is UTF-8.
    fileprivate init(startOfTextFile start: Data) {
        switch (start.first, start.dropFirst().first) {
            case (0xFF, 0xFE): self.init(utf16: start.dropFirst(2), .little)
            case (0xFE, 0xFF): self.init(utf16: start.dropFirst(2), .big)
            case (0xEF, 0xBB): self.init(decoding: start.dropFirst(3), as: UTF8.self)
            default: self.init(decoding: start, as: UTF8.self)
        }
    }

    private init(utf16 bytes: Data, _ order: ByteOrder) {
        let units = (0..<bytes.count / 2).lazy.compactMap { index in
            bytes.integer(UInt16.self, at: index * 2, order)
        }
        self.init(decoding: Array(units), as: UTF16.self)
    }
}

/// The parts of an XML file that can be before its first element, as their start and their end.
private let prologParts = [("<?", "?>"), ("<!--", "-->"), ("<!", ">")]

/// Returns the name of the first element in an XML text, without its namespace.
private func rootElement(of xml: Substring) -> Substring? {
    var rest = xml
    // A loop, because a file with thousands of comments must not use up the stack
    while let part = prologParts.first(where: { rest.hasPrefix($0.0) }) {
        guard let end = rest.range(of: part.1) else {
            return nil
        }
        rest = rest[end.upperBound...].drop(while: \.isWhitespace)
    }
    guard rest.first == "<" else {
        return nil
    }
    return rest.dropFirst()
        .prefix { !$0.isWhitespace && $0 != ">" && $0 != "/" }
        .split(separator: ":").last
}
