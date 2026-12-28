import Bytes
import Foundation

/// A text file that can be an XML file or the manifest of a video stream.
///
/// The start of the file can have spaces or a byte order mark. So the signature matches more files
/// than these two kinds.
enum TextFile: FileFormat {
    /// An XML file whose first element has a name. The name has no namespace prefix.
    case xml(root: Substring)
    /// A manifest for HTTP Live Streaming (HLS), which lists the parts of a stream.
    case liveStream

    static let signature: Signature = .any([
        "<", "#", " ", .byte(0x09...0x0D, at: 0), [0xEF, 0xBB, 0xBF], [0xFF, 0xFE], [0xFE, 0xFF],
    ])
    static let reads = FileTypeDataRequirement.prefix(startSize)
    /// The number of bytes at the start of a file to read.
    static let startSize = 16_384

    /// Returns the kind of a text file.
    ///
    /// This function reads only the start of the file, so the last character can be incomplete.
    /// Incomplete and invalid characters are not an error.
    ///
    /// - Parameter file: The file to read.
    /// - Returns: The kind, or `nil` for other texts.
    static func kinds(in file: ByteSection) -> Result<TextFile?, ByteReaderError> {
        file.decode(at: 0, upTo: startSize) { start in
            let text = String(startOfTextFile: start).drop(while: \.isWhitespace)
            if text.prefix(7).uppercased() == "#EXTM3U" {
                // Other playlists start with the same line, but they do not have the tags of HLS
                return text.uppercased().contains("#EXT-X-") ? .liveStream : nil
            }
            return rootElementName(of: text).map(TextFile.xml(root:))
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

/// The start and the end of the parts of an XML file that can contain any text.
///
/// These are processing instructions and comments.
private let freeTextParts = [("<?", "?>"), ("<!--", "-->")]

/// Returns the name of the first element in an XML text, without its namespace prefix.
private func rootElementName(of xml: Substring) -> Substring? {
    var rest = xml
    // This is a loop because recursion can use up the stack in a file with thousands of comments.
    // The condition is not a function, because that adds retains to each detection of an XML file.
    while let end = freeTextParts.contains(where: { rest.hasPrefix($0.0) })
        ? endOfFreeText(in: rest) : rest.hasPrefix("<!") ? endOfDeclaration(in: rest) : nil
    {
        rest = rest[end...].drop(while: \.isWhitespace)
    }
    guard rest.first == "<" else {
        return nil
    }
    // The loop also stops at a part without an end. It starts with `<!` or `<?`, and not with a name.
    return rest.dropFirst()
        .prefix { !$0.isWhitespace && !"!?>/".contains($0) }
        .split(separator: ":").last
}

/// Returns the end of the processing instruction or the comment at the start of a text.
///
/// - Returns: The place after the part, or `nil` if the text does not start with such a part, or if
///   the part has no end.
private func endOfFreeText(in text: Substring) -> String.Index? {
    freeTextParts.first { text.hasPrefix($0.0) }
        .flatMap { start, end in
            // The mark at the start is not a part of the end, as in the comment `<!-->-->`
            let content = text.index(text.startIndex, offsetBy: start.count)..<text.endIndex
            return text.range(of: end, range: content)?.upperBound
        }
}

/// Returns the end of the document type declaration at the start of a text.
///
/// The declaration can contain other declarations, for example the entities in SVG files from Adobe
/// Illustrator. Quoted text and comments in it can contain the character that ends a declaration.
///
/// - Returns: The place after the declaration, or `nil` if the declaration has no end.
private func endOfDeclaration(in text: Substring) -> String.Index? {
    var rest = text
    var openCount = 0
    while let place = rest.firstIndex(where: { "<>\"'".contains($0) }) {
        let mark = rest[place]
        let next = rest[place...].dropFirst()
        switch mark {
            case "<" where next.hasPrefix("?") || next.hasPrefix("!--"):
                guard let end = endOfFreeText(in: rest[place...]) else {
                    return nil
                }
                rest = rest[end...]
            case "<":
                openCount += 1
                rest = next
            case ">":
                openCount -= 1
                rest = next
                if openCount == 0 {
                    return rest.startIndex
                }
            default:
                guard let quote = next.firstIndex(of: mark) else {
                    return nil
                }
                rest = next[quote...].dropFirst()
        }
    }
    return nil
}
