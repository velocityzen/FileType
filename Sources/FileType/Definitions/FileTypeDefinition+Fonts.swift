extension FileTypeDefinition {
    /// Fonts.
    @ArrayBuilder<FileTypeDefinition> static var fonts: [FileTypeDefinition] {
        FileTypeDefinition(.woff2, ext: "woff2", mime: "font/woff2") {
            "wOF2"
            Signature.font(at: 4)
        }
        FileTypeDefinition(.woff, ext: "woff", mime: "font/woff") {
            "wOFF"
            Signature.font(at: 4)
        }
        FileTypeDefinition(.otf, ext: "otf", mime: "font/otf") { "OTTO\0" }
        // The byte after the version is the start of the number of tables, which is below 256
        FileTypeDefinition(.ttf, ext: "ttf", mime: "font/ttf") {
            AnyOf {
                [0x00, 0x01, 0x00, 0x00, 0x00]
                // The version in some fonts for Apple systems
                "true\0"
            }
        }
        FileTypeDefinition(.ttc, ext: "ttc", mime: "font/collection") { "ttcf" }
    }
}

extension Signature {
    /// The first four bytes of a TrueType or an OpenType font.
    ///
    /// - Parameter offset: The offset of the bytes in the file.
    fileprivate static func font(at offset: Int) -> Signature {
        .any([
            .bytes([0x00, 0x01, 0x00, 0x00], at: offset), .text("true", at: offset),
            .text("OTTO", at: offset),
        ])
    }
}
