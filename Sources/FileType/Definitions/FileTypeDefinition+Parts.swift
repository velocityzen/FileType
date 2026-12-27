/// The parts of a signature, for the block of a definition. A file must have all parts in the
/// block.
///
/// Text and bytes at the start of the file need no name, such as `"GIF"` and `[0xFF, 0xD8, 0xFF]`.
/// The other parts have a name without a dot in front, because Swift adds a line that starts with a
/// dot to the line before it.
extension FileTypeDefinition {
    /// The file has all of these parts. Use it inside ``AnyOf(_:)``.
    static func AllOf(@ListBuilder<Signature> _ parts: () -> [Signature]) -> Signature {
        .all(parts())
    }

    /// The file has one or more of these parts.
    static func AnyOf(@ListBuilder<Signature> _ parts: () -> [Signature]) -> Signature {
        .any(parts())
    }

    /// The file has these characters at an offset.
    static func Text(_ text: String, at offset: Int) -> Signature {
        .text(text, at: offset)
    }

    /// The file has these bytes at an offset.
    static func Binary(_ bytes: [UInt8], at offset: Int) -> Signature {
        .bytes(bytes, at: offset)
    }

    /// The byte at an offset is in a range.
    static func Byte(_ range: ClosedRange<UInt8>, at offset: Int) -> Signature {
        .byte(range, at: offset)
    }

    /// The byte at an offset has this value, if only the bits of the mask count.
    static func Bits(_ value: UInt8, mask: UInt8, at offset: Int) -> Signature {
        .bits(value, mask: mask, at: offset)
    }

    /// The number of bytes in the file is in a range.
    static func Size(_ range: ClosedRange<Int>) -> Signature {
        .size(range)
    }
}
