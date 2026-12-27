extension FormatRule {
    // These types have two rules: one for their usual start, and one for a tag in the directory
    private static let arw = FileType(type: .arw, ext: "arw", mime: "image/x-sony-arw")
    private static let dng = FileType(type: .dng, ext: "dng", mime: "image/x-adobe-dng")

    /// The rules for images.
    ///
    /// Raw images from cameras are often TIFF files, so their rules come before the one for TIFF.
    @ListBuilder<FormatRule> static var images: [FormatRule] {
        FormatRule(.jls, ext: "jls", mime: "image/jls") { [0xFF, 0xD8, 0xFF, 0xF7] }
        FormatRule(.jpg, ext: "jpg", mime: "image/jpeg") { [0xFF, 0xD8, 0xFF] }
        FormatRule(reads: .fullFile, check: pngFormat) {
            [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
        } types: {
            FileType(type: .png, ext: "png", mime: "image/png")
            FileType(type: .apng, ext: "apng", mime: "image/apng")
        }
        FormatRule(.gif, ext: "gif", mime: "image/gif") { "GIF" }
        FormatRule(.webp, ext: "webp", mime: "image/webp") { .riff("WEBP") }
        FormatRule(.bmp, ext: "bmp", mime: "image/bmp") { "BM" }
        FormatRule(.psd, ext: "psd", mime: "image/vnd.adobe.photoshop") { "8BPS" }
        FormatRule(.icns, ext: "icns", mime: "image/icns") { "icns" }
        FormatRule(.bpg, ext: "bpg", mime: "image/bpg") { [0x42, 0x50, 0x47, 0xFB] }
        FormatRule(.flif, ext: "flif", mime: "image/flif") { "FLIF" }
        FormatRule(.jxr, ext: "jxr", mime: "image/vnd.ms-photo") { [0x49, 0x49, 0xBC] }
        FormatRule(.ktx, ext: "ktx", mime: "image/ktx") {
            [0xAB, 0x4B, 0x54, 0x58, 0x20, 0x31, 0x31, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A]
        }
        FormatRule(.mie, ext: "mie", mime: "application/x-mie") {
            AnyOf {
                [0x7E, 0x10, 0x04]
                [0x7E, 0x18, 0x04]
            }
            Text("0MIE", at: 4)
        }
        FormatRule(.xcf, ext: "xcf", mime: "image/x-xcf") { "gimp xcf " }
        FormatRule(.jp2, ext: "jp2", mime: "image/jp2") { .jpeg2000("jp2 ") }
        FormatRule(.jpx, ext: "jpx", mime: "image/jpx") { .jpeg2000("jpx ") }
        FormatRule(.jpm, ext: "jpm", mime: "image/jpm") { .jpeg2000("jpm ") }
        FormatRule(.orf, ext: "orf", mime: "image/x-olympus-orf") {
            [0x49, 0x49, 0x52, 0x4F, 0x08, 0x00, 0x00, 0x00, 0x18]
        }
        FormatRule(.raf, ext: "raf", mime: "image/x-fujifilm-raf") { "FUJIFILMCCD-RAW" }
        FormatRule(.rw2, ext: "rw2", mime: "image/x-panasonic-rw2") {
            [0x49, 0x49, 0x55, 0x00, 0x18, 0x00, 0x00, 0x00, 0x88, 0xE7, 0x74, 0xD8]
        }
        FormatRule(.cr2, ext: "cr2", mime: "image/x-canon-cr2") {
            .tiff
            Text("CR", at: 8)
        }
        FormatRule(.nef, ext: "nef", mime: "image/x-nikon-nef") {
            .tiff
            AnyOf {
                Binary([0x1C, 0x00, 0xFE, 0x00], at: 8)
                Binary([0x1F, 0x00, 0x0B, 0x00], at: 8)
            }
        }
        FormatRule(dng) {
            .tiff
            AnyOf {
                Binary([0x08, 0x00, 0x00, 0x00, 0x2D, 0x00, 0xFE, 0x00], at: 4)
                Binary([0x08, 0x00, 0x00, 0x00, 0x27, 0x00, 0xFE, 0x00], at: 4)
            }
        }
        // A tag in the directory of a TIFF file gives the camera format
        FormatRule(reads: .fullFile, check: tiffFormat) {
            .tiff
        } types: {
            dng
            arw
        }
        FormatRule(arw) {
            .tiff
            AnyOf {
                Binary([0x10, 0xFB, 0x86, 0x01], at: 4)
                Binary([0x08, 0x00, 0x00, 0x00], at: 4)
            }
            Binary(
                [
                    0x00, 0xFE, 0x00, 0x04, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00,
                    0x03, 0x01,
                ],
                at: 9
            )
        }
        FormatRule(.tif, ext: "tif", mime: "image/tiff") {
            AnyOf {
                .tiff
                [0x4D, 0x4D, 0x00, 0x2A]
            }
        }
    }
}

extension Signature {
    /// A little-endian TIFF file.
    fileprivate static let tiff: Signature = [0x49, 0x49, 0x2A, 0x00]

    /// A JPEG 2000 file of a type.
    static func jpeg2000(_ type: String) -> Signature {
        .all([
            [0x00, 0x00, 0x00, 0x0C, 0x6A, 0x50, 0x20, 0x20, 0x0D, 0x0A, 0x87, 0x0A],
            .text(type, at: 20),
        ])
    }

    /// A RIFF file of a type.
    static func riff(_ type: String) -> Signature {
        .all(["RIFF", .text(type, at: 8)])
    }
}
