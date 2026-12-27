import Bytes
import Foundation

/// The number of bytes at the start of a text file that decide about its format.
let manifestStartSize = 16_384

/// Recognizes the manifest of a video stream: HLS, MPEG-DASH or Smooth Streaming.
///
/// The start of the file decides. A character that is cut at the end of the start is not an error,
/// and a character that is not valid is not an error either.
func manifestFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: 0, upTo: manifestStartSize) { start in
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
    fileprivate init(startOfTextFile start: RawSpan) {
        switch start.integer(UInt16.self, at: 0, order: .bigEndian) {
            case 0xFFFE: self.init(utf16: start.extracting(droppingFirst: 2), .littleEndian)
            case 0xFEFF: self.init(utf16: start.extracting(droppingFirst: 2), .bigEndian)
            case 0xEFBB: self.init(repairing: start.extracting(droppingFirst: 3))
            default: self.init(repairing: start)
        }
    }

    private init(utf16 bytes: RawSpan, _ order: ByteOrder) {
        var units: [UInt16] = []
        units.reserveCapacity(bytes.byteCount / 2)
        // A loop, because a closure cannot use the span
        for offset in stride(from: 0, to: bytes.byteCount, by: 2) {
            if let unit = bytes.integer(UInt16.self, at: offset, order: order) {
                units.append(unit)
            }
        }
        self.init(decoding: units, as: UTF16.self)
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
