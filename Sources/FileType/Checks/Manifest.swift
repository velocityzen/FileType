import Bytes
import Foundation

/// The number of bytes at the start of a text file that the search for a manifest uses.
let manifestStartSize = 16_384

/// Returns the type of a text file that can be the manifest of a video stream.
///
/// A manifest lists the parts of a stream. This function recognizes manifests for HTTP Live
/// Streaming (HLS), MPEG-DASH and Smooth Streaming.
///
/// It reads only the start of the file, so the last character can be incomplete. Incomplete and
/// invalid characters are not an error.
func manifestType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: 0, upTo: manifestStartSize) { start in
        let text = String(startOfTextFile: start).drop(while: \.isWhitespace)
        if text.prefix(7).uppercased() == "#EXTM3U" {
            // Other playlists start with the same line, but they do not have the tags of HLS
            return text.uppercased().contains("#EXT-X-") ? .m3u : nil
        }
        return switch rootElementName(of: text) {
            case "MPD": .mpd
            case "SmoothStreamingMedia": .ism
            default: nil
        }
    }
}

extension String {
    /// Creates a string from the start of a text file.
    ///
    /// The byte order mark at the start of the file shows the encoding. A file without a mark is
    /// UTF-8.
    fileprivate init(startOfTextFile start: RawSpan) {
        switch start.integer(UInt16.self, at: 0, order: .bigEndian) {
            case 0xFFFE: self.init(utf16: start.extracting(droppingFirst: 2), order: .littleEndian)
            case 0xFEFF: self.init(utf16: start.extracting(droppingFirst: 2), order: .bigEndian)
            case 0xEFBB: self.init(repairing: start.extracting(droppingFirst: 3))
            default: self.init(repairing: start)
        }
    }

    /// Creates a string from UTF-16 bytes. Invalid characters become replacement characters.
    private init(utf16 bytes: RawSpan, order: ByteOrder) {
        var units: [UInt16] = []
        units.reserveCapacity(bytes.byteCount / 2)
        // This is a loop because a closure cannot capture the span
        for offset in stride(from: 0, to: bytes.byteCount, by: 2) {
            if let unit = bytes.integer(UInt16.self, at: offset, order: order) {
                units.append(unit)
            }
        }
        self.init(decoding: units, as: UTF16.self)
    }
}

/// The start and the end of each part that can come before the first element of an XML file.
///
/// These are processing instructions, comments and the document type declaration.
private let prologParts = [("<?", "?>"), ("<!--", "-->"), ("<!", ">")]

/// Returns the name of the first element in an XML text, without its namespace prefix.
private func rootElementName(of xml: Substring) -> Substring? {
    var rest = xml
    // This is a loop because recursion can use up the stack in a file with thousands of comments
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
