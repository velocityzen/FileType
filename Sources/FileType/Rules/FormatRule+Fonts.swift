extension FormatRule {
    /// The rules for fonts.
    @ListBuilder<FormatRule> static var fonts: [FormatRule] {
        FormatRule(
            .woff2,
            ext: "woff2",
            mime: "font/woff2",
            signature: .all(["wOF2", .font(at: 4)])
        )
        FormatRule(.woff, ext: "woff", mime: "font/woff", signature: .all(["wOFF", .font(at: 4)]))
        FormatRule(.otf, ext: "otf", mime: "font/otf", signature: "OTTO\0")
        FormatRule(.ttf, ext: "ttf", mime: "font/ttf", signature: [0x00, 0x01, 0x00, 0x00, 0x00])
        FormatRule(.ttc, ext: "ttc", mime: "font/collection", signature: "ttcf")
    }
}

extension Signature {
    /// The start of a TrueType or an OpenType font.
    fileprivate static func font(at offset: Int) -> Signature {
        .any([.bytes([0x00, 0x01, 0x00, 0x00], at: offset), .text("OTTO", at: offset)])
    }
}
