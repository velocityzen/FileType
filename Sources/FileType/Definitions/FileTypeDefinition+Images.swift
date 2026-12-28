extension FileTypeDefinition {
    // These types have two definitions. For the raw images, one matches the usual start of the file,
    // and the other one looks for a tag in the TIFF directories.
    private static let arw = FileType(type: .arw, ext: "arw", mime: "image/x-sony-arw")
    private static let dng = FileType(type: .dng, ext: "dng", mime: "image/x-adobe-dng")
    private static let nef = FileType(type: .nef, ext: "nef", mime: "image/x-nikon-nef")
    private static let png = FileType(type: .png, ext: "png", mime: "image/png")

    /// Images.
    ///
    /// Many raw images from cameras are TIFF files with extra data, so their definitions come
    /// before the definition of TIFF.
    @ArrayBuilder<FileTypeDefinition> static var images: [FileTypeDefinition] {
        FileTypeDefinition(.jls, ext: "jls", mime: "image/jls") { [0xFF, 0xD8, 0xFF, 0xF7] }
        FileTypeDefinition(.jpg, ext: "jpg", mime: "image/jpeg") { [0xFF, 0xD8, 0xFF] }
        FileTypeDefinition(reads: .fullFile, check: pngType(of:)) {
            .png
        } types: {
            png
            FileType(type: .apng, ext: "apng", mime: "image/apng")
        }
        // The check finds nothing if a chunk before the pixels is damaged. No other type has this
        // signature, so it is enough for such a file.
        FileTypeDefinition(png) { .png }
        FileTypeDefinition(.gif, ext: "gif", mime: "image/gif") {
            AnyOf {
                "GIF87a"
                "GIF89a"
            }
        }
        FileTypeDefinition(.webp, ext: "webp", mime: "image/webp") { .riff("WEBP") }
        FileTypeDefinition(.bmp, ext: "bmp", mime: "image/bmp") {
            "BM"
            // The offset of the pixels is smaller than 16 MB, and the next header has 12 to 124 bytes.
            // A text cannot have these zeros.
            Binary([0x00], at: 13)
            Byte(12...124, at: 14)
            Binary([0x00, 0x00, 0x00], at: 15)
        }
        FileTypeDefinition(.psd, ext: "psd", mime: "image/vnd.adobe.photoshop") { "8BPS" }
        FileTypeDefinition(.icns, ext: "icns", mime: "image/icns") { "icns" }
        FileTypeDefinition(.bpg, ext: "bpg", mime: "image/bpg") { [0x42, 0x50, 0x47, 0xFB] }
        FileTypeDefinition(.flif, ext: "flif", mime: "image/flif") { "FLIF" }
        FileTypeDefinition(.jxr, ext: "jxr", mime: "image/vnd.ms-photo") { [0x49, 0x49, 0xBC] }
        FileTypeDefinition(.ktx, ext: "ktx", mime: "image/ktx") {
            [0xAB, 0x4B, 0x54, 0x58, 0x20, 0x31, 0x31, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A]
        }
        FileTypeDefinition(.mie, ext: "mie", mime: "application/x-mie") {
            AnyOf {
                [0x7E, 0x10, 0x04]
                [0x7E, 0x18, 0x04]
            }
            Text("0MIE", at: 4)
        }
        FileTypeDefinition(.xcf, ext: "xcf", mime: "image/x-xcf") { "gimp xcf " }
        FileTypeDefinition(.jp2, ext: "jp2", mime: "image/jp2") { .jpeg2000("jp2 ") }
        FileTypeDefinition(.jpx, ext: "jpx", mime: "image/jpx") { .jpeg2000("jpx ") }
        FileTypeDefinition(.jpm, ext: "jpm", mime: "image/jpm") { .jpeg2000("jpm ") }
        FileTypeDefinition(.orf, ext: "orf", mime: "image/x-olympus-orf") {
            // The letters are different for each camera. The offset of the first directory comes
            // after them, and it is always 8. A text cannot have its zeros.
            AnyOf {
                // "IIRO"
                [0x49, 0x49, 0x52, 0x4F, 0x08, 0x00, 0x00, 0x00]
                // "IIRS"
                [0x49, 0x49, 0x52, 0x53, 0x08, 0x00, 0x00, 0x00]
                // "MMOR", with big-endian numbers
                [0x4D, 0x4D, 0x4F, 0x52, 0x00, 0x00, 0x00, 0x08]
            }
        }
        FileTypeDefinition(.raf, ext: "raf", mime: "image/x-fujifilm-raf") { "FUJIFILMCCD-RAW" }
        FileTypeDefinition(.rw2, ext: "rw2", mime: "image/x-panasonic-rw2") {
            [0x49, 0x49, 0x55, 0x00, 0x18, 0x00, 0x00, 0x00, 0x88, 0xE7, 0x74, 0xD8]
        }
        FileTypeDefinition(.cr2, ext: "cr2", mime: "image/x-canon-cr2") {
            .tiff
            Text("CR", at: 8)
        }
        FileTypeDefinition(nef) {
            .tiff
            AnyOf {
                Binary([0x1C, 0x00, 0xFE, 0x00], at: 8)
                Binary([0x1F, 0x00, 0x0B, 0x00], at: 8)
            }
        }
        FileTypeDefinition(dng) {
            .tiff
            AnyOf {
                Binary([0x08, 0x00, 0x00, 0x00, 0x2D, 0x00, 0xFE, 0x00], at: 4)
                Binary([0x08, 0x00, 0x00, 0x00, 0x27, 0x00, 0xFE, 0x00], at: 4)
            }
        }
        // A tag in the TIFF directories shows which raw format the file has
        FileTypeDefinition(reads: .fullFile, check: tiffType(of:)) {
            .tiffInAnyOrder
        } types: {
            dng
            arw
            nef
            FileType(type: .pef, ext: "pef", mime: "image/x-pentax-pef")
        }
        FileTypeDefinition(arw) {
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
        FileTypeDefinition(.tif, ext: "tif", mime: "image/tiff") { .tiffInAnyOrder }
    }
}

extension Signature {
    /// A PNG file. The line breaks in it show whether a program changed the file like a text.
    fileprivate static let png: Signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    /// A TIFF file with little-endian numbers.
    fileprivate static let tiff: Signature = [0x49, 0x49, 0x2A, 0x00]
    /// A TIFF file with little-endian or big-endian numbers.
    fileprivate static let tiffInAnyOrder: Signature = .any([.tiff, [0x4D, 0x4D, 0x00, 0x2A]])

    /// A JPEG 2000 file with the given brand, which is a code of four characters.
    static func jpeg2000(_ brand: String) -> Signature {
        .all([
            [0x00, 0x00, 0x00, 0x0C, 0x6A, 0x50, 0x20, 0x20, 0x0D, 0x0A, 0x87, 0x0A],
            .text(brand, at: 20),
        ])
    }

    /// A RIFF file with the given form type, such as `WEBP` or `WAVE`.
    static func riff(_ formType: String) -> Signature {
        .all(["RIFF", .text(formType, at: 8)])
    }
}
