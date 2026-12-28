// The parts of a signature, for use in the closure of a definition. A file must have all parts in
// the closure:
//
//     FileTypeDefinition(.aif, ext: "aif", mime: "audio/aiff") {
//         "FORM"
//         AnyOf {
//             Text("AIFF", at: 8)
//             Text("AIFC", at: 8)
//         }
//     }
//
// Text or bytes at the start of the file do not need a function. Write them as a literal, such as
// "GIF" or [0xFF, 0xD8, 0xFF].
//
// The functions start with an uppercase letter, like the views in SwiftUI, because they are the
// elements of a result builder. A definition cannot always use the cases of `Signature` directly.
// Swift reads a line that starts with a dot as a continuation of the line before it.
extension FileTypeDefinition {
    /// The file has all of the given parts.
    ///
    /// Use this function inside ``AnyOf(_:)``. The closure of a definition already needs all parts.
    static func AllOf(@ArrayBuilder<Signature> _ parts: () -> [Signature]) -> Signature {
        .all(parts())
    }

    /// The file has one or more of the given parts.
    static func AnyOf(@ArrayBuilder<Signature> _ parts: () -> [Signature]) -> Signature {
        .any(parts())
    }

    /// The file has the given text at an offset, in UTF-8.
    static func Text(_ text: String, at offset: Int) -> Signature {
        .text(text, at: offset)
    }

    /// The file has the given bytes at an offset.
    static func Binary(_ bytes: [UInt8], at offset: Int) -> Signature {
        .bytes(bytes, at: offset)
    }

    /// The byte at an offset is in a range of values.
    static func Byte(_ range: ClosedRange<UInt8>, at offset: Int) -> Signature {
        .byte(range, at: offset)
    }

    /// The byte at an offset has the given value in the bits that are set in the mask.
    ///
    /// The other bits of the byte can have any value. They must be zero in the given value.
    static func Bits(_ value: UInt8, mask: UInt8, at offset: Int) -> Signature {
        .bits(value, mask: mask, at: offset)
    }

    /// The size of the file, in bytes, is in a range.
    static func Size(_ range: ClosedRange<Int>) -> Signature {
        .size(range)
    }
}
