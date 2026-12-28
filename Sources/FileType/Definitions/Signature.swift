import Bytes

/// A condition that the first bytes of a file must meet.
///
/// Most file formats start with a fixed sequence of bytes. For example, a GIF image starts with the
/// letters `GIF`. You can write such a signature as a string or as an array of bytes:
///
/// ```swift
/// let gif: Signature = "GIF"
/// let jpeg: Signature = [0xFF, 0xD8, 0xFF]
/// ```
///
/// For signatures with several parts, combine the cases of this enumeration. The definitions of the
/// file types use shorter names for this, such as `AnyOf` and `Text`.
///
/// A signature is a value and not a closure, so it can also tell how many bytes it needs. See
/// ``length``.
enum Signature: Sendable {
    /// The file has the given bytes at an offset.
    case bytes([UInt8], at: Int)
    /// The byte at an offset is in a range of values.
    case byte(ClosedRange<UInt8>, at: Int)
    /// The byte at an offset has the given value in the bits that are set in the mask.
    ///
    /// The other bits of the byte can have any value. They must be zero in the given value.
    case bits(UInt8, mask: UInt8, at: Int)
    /// The size of the file, in bytes, is in a range.
    case size(ClosedRange<Int>)
    /// The file matches all of the given signatures.
    case all([Signature])
    /// The file matches one or more of the given signatures.
    case any([Signature])
}

extension Signature {
    /// The file has the given text at an offset, in UTF-8.
    static func text(_ text: String, at offset: Int = 0) -> Signature {
        .bytes(Array(text.utf8), at: offset)
    }

    /// The number of bytes at the start of a file that ``matches(_:)`` needs.
    var length: Int {
        switch self {
            case .bytes(let bytes, let offset): offset + bytes.count
            case .byte(_, let offset), .bits(_, _, let offset): offset + 1
            // One more byte shows that the file is larger than the range permits
            case .size(let range):
                range.upperBound == .max ? range.lowerBound : range.upperBound + 1
            case .all(let parts), .any(let parts): parts.map(\.length).max() ?? 0
        }
    }

    /// Returns a Boolean value that indicates whether a file has the signature.
    ///
    /// - Parameter start: The first bytes of the file. Pass at least ``length`` bytes, or the whole
    ///   file if it is shorter.
    func matches(_ start: RawSpan) -> Bool {
        switch self {
            case .bytes(let bytes, let offset): return start.hasBytes(bytes, at: offset)
            case .byte(let range, let offset):
                return start.byte(at: offset).map(range.contains) ?? false
            case .bits(let value, let mask, let offset):
                return start.byte(at: offset).map { $0 & mask == value } ?? false
            case .size(let range): return range.contains(start.byteCount)
            // These are loops because a closure cannot capture the span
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
    /// Creates a signature for a file that starts with the given bytes.
    init(arrayLiteral bytes: UInt8...) {
        self = .bytes(bytes, at: 0)
    }
}

extension Signature: ExpressibleByStringLiteral {
    /// Creates a signature for a file that starts with the given text.
    init(stringLiteral text: String) {
        self = .text(text)
    }
}

extension RawSpan {
    /// Returns the byte at an offset, or `nil` if the span ends before it.
    fileprivate func byte(at offset: Int) -> UInt8? {
        // For one byte, the order makes no difference
        integer(UInt8.self, at: offset, order: .bigEndian)
    }

    /// Returns a Boolean value that indicates whether the span has the given bytes at an offset.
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
