extension FormatRule {
    /// The rules for images, audio and video in an ISO media file, such as HEIC and MP4.
    ///
    /// The brand at the start of the file gives the type. The rule for any brand is the last one.
    @ListBuilder<FormatRule> static var isoMedia: [FormatRule] {
        FormatRule(
            .avif,
            ext: "avif",
            mime: "image/avif",
            signature: .any([.brand("avif"), .brand("avis")])
        )
        FormatRule(
            .heic,
            ext: "heic",
            mime: "image/heic",
            signature: .any([.brand("heic"), .brand("heix")])
        )
        FormatRule(
            .heic,
            ext: "heic",
            mime: "image/heic-sequence",
            signature: .any([.brand("hevc"), .brand("hevx")])
        )
        FormatRule(.heic, ext: "heic", mime: "image/heif-sequence", signature: .brand("msf1"))
        FormatRule(.heic, ext: "heic", mime: "image/heif", signature: .brand("mif1"))
        FormatRule(
            .mov,
            ext: "mov",
            mime: "video/quicktime",
            signature: .any([
                .brand("qt"),
                // An old QuickTime file has no brand, and starts with one of its other parts
                .text("free", at: 4), .text("mdat", at: 4), .text("moov", at: 4),
                .text("wide", at: 4),
            ])
        )
        FormatRule(.m4v, ext: "m4v", mime: "video/x-m4v", signature: .brand("M4V"))
        FormatRule(.m4p, ext: "m4p", mime: "video/mp4", signature: .brand("M4P"))
        FormatRule(.m4b, ext: "m4b", mime: "audio/mp4", signature: .brand("M4B"))
        FormatRule(.m4a, ext: "m4a", mime: "audio/x-m4a", signature: .brand("M4A"))
        FormatRule(.f4v, ext: "f4v", mime: "video/mp4", signature: .brand("F4V"))
        FormatRule(.f4p, ext: "f4p", mime: "video/mp4", signature: .brand("F4P"))
        FormatRule(.f4a, ext: "f4a", mime: "audio/mp4", signature: .brand("F4A"))
        FormatRule(.f4b, ext: "f4b", mime: "audio/mp4", signature: .brand("F4B"))
        FormatRule(.cr3, ext: "cr3", mime: "image/x-canon-cr3", signature: .brand("crx"))
        FormatRule(.threeg2, ext: "3g2", mime: "video/3gpp2", signature: .brand("3g2"))
        FormatRule(.threegp, ext: "3gp", mime: "video/3gpp", signature: .brand("3g"))
        FormatRule(.mp4, ext: "mp4", mime: "video/mp4", signature: .brand(""))
    }
}

extension Signature {
    /// An ISO media file with a brand.
    fileprivate static func brand(_ brand: String) -> Signature {
        .text("ftyp" + brand, at: 4)
    }
}
