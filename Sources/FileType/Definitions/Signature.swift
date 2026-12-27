import Bytes

/// A condition on the first bytes of a file.
///
/// A signature is a plain value, so the definitions can also say how many bytes they need.
enum Signature: Sendable {
    /// The file has these bytes at an offset.
    case bytes([UInt8], at: Int)
    /// The byte at an offset is in a range.
    case byte(ClosedRange<UInt8>, at: Int)
    /// The byte at an offset has this value, if only the bits of the mask count.
    case bits(UInt8, mask: UInt8, at: Int)
    /// The number of bytes in the file is in a range.
    case size(ClosedRange<Int>)
    case all([Signature])
    case any([Signature])
}

extension Signature {
    /// The file has these characters at an offset.
    static func text(_ text: String, at offset: Int = 0) -> Signature {
        .bytes(Array(text.utf8), at: offset)
    }

    /// The number of bytes at the start of a file that decide about the signature.
    var length: Int {
        switch self {
            case .bytes(let bytes, let offset): offset + bytes.count
            case .byte(_, let offset), .bits(_, _, let offset): offset + 1
            // One more byte shows that the file is longer than the range permits
            case .size(let range):
                range.upperBound == .max ? range.lowerBound : range.upperBound + 1
            case .all(let parts), .any(let parts): parts.map(\.length).max() ?? 0
        }
    }

    /// Returns `true` if a file that starts with these bytes has the signature.
    ///
    /// - Parameter start: The start of the file. It has fewer than ``length`` bytes only if the
    ///   file ends there.
    func matches(_ start: RawSpan) -> Bool {
        switch self {
            case .bytes(let bytes, let offset): return start.hasBytes(bytes, at: offset)
            case .byte(let range, let offset):
                return start.byte(at: offset).map(range.contains) ?? false
            case .bits(let value, let mask, let offset):
                return start.byte(at: offset).map { $0 & mask == value } ?? false
            case .size(let range): return range.contains(start.byteCount)
            // These are loops, because a closure cannot use the span
            case .all(let parts):
                for part in parts where !part.matches(start) {
                    return false
                }
                return true
            case .any(let parts):
                for part in parts where part.matches(start) {
                    return true
                }
                return false
        }
    }
}

extension Signature: ExpressibleByArrayLiteral {
    /// The file starts with these bytes.
    init(arrayLiteral bytes: UInt8...) {
        self = .bytes(bytes, at: 0)
    }
}

extension Signature: ExpressibleByStringLiteral {
    /// The file starts with these characters.
    init(stringLiteral text: String) {
        self = .text(text)
    }
}

extension RawSpan {
    fileprivate func byte(at offset: Int) -> UInt8? {
        // The order says nothing about one byte
        integer(UInt8.self, at: offset, order: .bigEndian)
    }

    fileprivate func hasBytes(_ bytes: [UInt8], at offset: Int) -> Bool {
        guard bytes.count <= byteCount - offset else {
            return false
        }
        for index in bytes.indices
        where unsafeLoad(fromByteOffset: offset + index, as: UInt8.self) != bytes[index] {
            return false
        }
        return true
    }
}
