extension FormatRule {
    /// The rules for images, audio and video in an ISO media file, such as HEIC and MP4.
    ///
    /// The brand at the start of the file gives the type. The rule for any brand is the last one.
    @ListBuilder<FormatRule> static var isoMedia: [FormatRule] {
        FormatRule(.avif, ext: "avif", mime: "image/avif") { .brand("avif", "avis") }
        FormatRule(.heic, ext: "heic", mime: "image/heic") { .brand("heic", "heix") }
        FormatRule(.heic, ext: "heic", mime: "image/heic-sequence") { .brand("hevc", "hevx") }
        FormatRule(.heic, ext: "heic", mime: "image/heif-sequence") { .brand("msf1") }
        FormatRule(.heic, ext: "heic", mime: "image/heif") { .brand("mif1") }
        FormatRule(.mov, ext: "mov", mime: "video/quicktime") {
            AnyOf {
                .brand("qt")
                // An old QuickTime file has no brand, and starts with one of its other parts
                Text("free", at: 4)
                Text("mdat", at: 4)
                Text("moov", at: 4)
                Text("wide", at: 4)
            }
        }
        FormatRule(.m4v, ext: "m4v", mime: "video/x-m4v") { .brand("M4V") }
        FormatRule(.m4p, ext: "m4p", mime: "video/mp4") { .brand("M4P") }
        FormatRule(.m4b, ext: "m4b", mime: "audio/mp4") { .brand("M4B") }
        FormatRule(.m4a, ext: "m4a", mime: "audio/x-m4a") { .brand("M4A") }
        FormatRule(.f4v, ext: "f4v", mime: "video/mp4") { .brand("F4V") }
        FormatRule(.f4p, ext: "f4p", mime: "video/mp4") { .brand("F4P") }
        FormatRule(.f4a, ext: "f4a", mime: "audio/mp4") { .brand("F4A") }
        FormatRule(.f4b, ext: "f4b", mime: "audio/mp4") { .brand("F4B") }
        FormatRule(.cr3, ext: "cr3", mime: "image/x-canon-cr3") { .brand("crx") }
        FormatRule(.threeg2, ext: "3g2", mime: "video/3gpp2") { .brand("3g2") }
        FormatRule(.threegp, ext: "3gp", mime: "video/3gpp") { .brand("3g") }
        FormatRule(.mp4, ext: "mp4", mime: "video/mp4") { .brand("") }
    }
}

extension Signature {
    /// An ISO media file with a brand.
    fileprivate static func brand(_ brand: String) -> Signature {
        .text("ftyp" + brand, at: 4)
    }

    /// An ISO media file with one of two brands.
    fileprivate static func brand(_ first: String, _ second: String) -> Signature {
        .any([.brand(first), .brand(second)])
    }
}
