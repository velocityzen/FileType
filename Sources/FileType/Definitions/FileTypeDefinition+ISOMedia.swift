extension FileTypeDefinition {
    /// Images, audio and video in an ISO media file, such as HEIC and MP4.
    ///
    /// These files start with a brand, which is a code of four characters for the format. The brand
    /// decides the type. The last two definitions match any other brand.
    @ArrayBuilder<FileTypeDefinition> static var isoMedia: [FileTypeDefinition] {
        FileTypeDefinition(avif) {
            AnyOf {
                .brand("avif", "avis")
                // An image with the short header has the format of its content after the brand
                AllOf {
                    .brand("mif3")
                    Text("avif", at: 12)
                }
            }
        }
        FileTypeDefinition(.heic, ext: "heic", mime: "image/heic") {
            .brand("heic", "heix", "heim", "heis")
        }
        FileTypeDefinition(.heic, ext: "heic", mime: "image/heic-sequence") {
            .brand("hevc", "hevx", "hevm", "hevs")
        }
        FileTypeDefinition(.heic, ext: "heic", mime: "image/heif-sequence") { .brand("msf1") }
        FileTypeDefinition(heif) { .brand("mif1", "mif3") }
        FileTypeDefinition(.mov, ext: "mov", mime: "video/quicktime") {
            AnyOf {
                .brand("qt")
                // An old QuickTime file has no brand. It starts with one of these parts.
                Text("mdat", at: 4)
                Text("moov", at: 4)
                // A text can also have these words. The first byte is a part of the size, and no
                // text has such a small byte.
                AllOf {
                    Byte(0...8, at: 0)
                    AnyOf {
                        Text("free", at: 4)
                        Text("skip", at: 4)
                        Text("wide", at: 4)
                    }
                }
            }
        }
        FileTypeDefinition(.m4v, ext: "m4v", mime: "video/x-m4v") { .brand("M4V") }
        FileTypeDefinition(.m4p, ext: "m4p", mime: "audio/mp4") { .brand("M4P") }
        FileTypeDefinition(.m4b, ext: "m4b", mime: "audio/mp4") { .brand("M4B") }
        FileTypeDefinition(.m4a, ext: "m4a", mime: "audio/x-m4a") { .brand("M4A") }
        FileTypeDefinition(.f4v, ext: "f4v", mime: "video/mp4") { .brand("F4V") }
        FileTypeDefinition(.f4p, ext: "f4p", mime: "video/mp4") { .brand("F4P") }
        FileTypeDefinition(.f4a, ext: "f4a", mime: "audio/mp4") { .brand("F4A") }
        FileTypeDefinition(.f4b, ext: "f4b", mime: "audio/mp4") { .brand("F4B") }
        FileTypeDefinition(.cr3, ext: "cr3", mime: "image/x-canon-cr3") { .brand("crx") }
        FileTypeDefinition(.threeg2, ext: "3g2", mime: "video/3gpp2") { .brand("3g2") }
        FileTypeDefinition(.threegp, ext: "3gp", mime: "video/3gpp") { .brand("3g") }
        // An AVIF image also has the general brands of HEIF, so it comes first
        FileTypeDefinition(CompatibleBrand.self) {
            Kind(brands: "avif", "avis") { avif }
            Kind(
                brands: "heic",
                "heix",
                "heim",
                "heis",
                "hevc",
                "hevx",
                "hevm",
                "hevs",
                "mif1",
                "msf1",
                "miaf"
            ) { heif }
        }
        FileTypeDefinition(.mp4, ext: "mp4", mime: "video/mp4") { .brand("") }
    }

    private static let avif = FileType(type: .avif, ext: "avif", mime: "image/avif")
    private static let heif = FileType(type: .heic, ext: "heic", mime: "image/heif")
}

extension Signature {
    /// An ISO media file with a brand that starts with the given text.
    fileprivate static func brand(_ brand: String) -> Signature {
        .text("ftyp" + brand, at: 4)
    }

    /// An ISO media file with one of the given brands.
    ///
    /// Like ``brand(_:)``, this function also accepts the start of a brand.
    fileprivate static func brand(_ brands: String...) -> Signature {
        .any(brands.map { .brand($0) })
    }
}
