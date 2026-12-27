/// The rules for images and for color profiles.
extension FormatRule {
    static let bmp = FormatRule(.bmp, "BM")
    static let bpg = FormatRule(.bpg, [0x42, 0x50, 0x47, 0xFB])
    static let cur = FormatRule(.cur, [0x00, 0x00, 0x02, 0x00])
    static let flif = FormatRule(.flif, "FLIF")
    static let gif = FormatRule(.gif, "GIF")
    static let icc = FormatRule(.icc, .text("acsp", at: 36))
    static let icns = FormatRule(.icns, "icns")
    static let ico = FormatRule(.ico, [0x00, 0x00, 0x01, 0x00])
    static let jls = FormatRule(.jls, [0xFF, 0xD8, 0xFF, 0xF7])
    static let jpg = FormatRule(.jpg, [0xFF, 0xD8, 0xFF])
    static let jxr = FormatRule(.jxr, [0x49, 0x49, 0xBC])
    static let ktx = FormatRule(
        .ktx, [0xAB, 0x4B, 0x54, 0x58, 0x20, 0x31, 0x31, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A])
    static let mie = FormatRule(
        .mie,
        .all([.any([[0x7E, 0x10, 0x04], [0x7E, 0x18, 0x04]]), .text("0MIE", at: 4)]))
    static let png = FormatRule(
        [.png, .apng], [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
        reads: .fullFile, check: pngFormat)
    static let psd = FormatRule(.psd, "8BPS")
    static let webp = FormatRule(.webp, .riff("WEBP"))
    static let xcf = FormatRule(.xcf, "gimp xcf ")

    // Images in a file with a brand

    static let avif = FormatRule(.avif, .any([.brand("avif"), .brand("avis")]))
    static let heic = FormatRule(.heic, .any([.brand("heic"), .brand("heix")]))
    static let heicSequence = FormatRule(.heicSequence, .any([.brand("hevc"), .brand("hevx")]))
    static let heif = FormatRule(.heif, .brand("mif1"))
    static let heifSequence = FormatRule(.heifSequence, .brand("msf1"))

    // JPEG 2000 and JPEG XL

    static let j2c = FormatRule(.j2c, [0xFF, 0x4F, 0xFF, 0x51])
    static let jp2 = FormatRule(.jp2, .jpeg2000("jp2 "))
    static let jpm = FormatRule(.jpm, .jpeg2000("jpm "))
    static let jpx = FormatRule(.jpx, .jpeg2000("jpx "))
    static let jxl = FormatRule(
        .jxl,
        .any([
            // Two bytes also occur in other files, so a very short file does not count
            .all([[0xFF, 0x0A], .size(24 ... .max)]),
            [0x00, 0x00, 0x00, 0x0C, 0x4A, 0x58, 0x4C, 0x20, 0x0D, 0x0A, 0x87, 0x0A],
        ]))

    // Raw images from cameras. Most of them are TIFF files.

    static let arw = FormatRule(
        .arw,
        .all([
            .tiff,
            .any([
                .bytes([0x10, 0xFB, 0x86, 0x01], at: 4), .bytes([0x08, 0x00, 0x00, 0x00], at: 4),
            ]),
            .bytes(
                [
                    0x00, 0xFE, 0x00, 0x04, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00,
                    0x03, 0x01,
                ], at: 9),
        ]))
    static let cr2 = FormatRule(.cr2, .all([.tiff, .text("CR", at: 8)]))
    static let cr3 = FormatRule(.cr3, .brand("crx"))
    static let dng = FormatRule(
        .dng,
        .all([
            .tiff,
            .any([
                .bytes([0x08, 0x00, 0x00, 0x00, 0x2D, 0x00, 0xFE, 0x00], at: 4),
                .bytes([0x08, 0x00, 0x00, 0x00, 0x27, 0x00, 0xFE, 0x00], at: 4),
            ]),
        ]))
    static let nef = FormatRule(
        .nef,
        .all([
            .tiff,
            .any([
                .bytes([0x1C, 0x00, 0xFE, 0x00], at: 8), .bytes([0x1F, 0x00, 0x0B, 0x00], at: 8),
            ]),
        ]))
    static let orf = FormatRule(.orf, [0x49, 0x49, 0x52, 0x4F, 0x08, 0x00, 0x00, 0x00, 0x18])
    static let raf = FormatRule(.raf, "FUJIFILMCCD-RAW")
    /// A tag in the directory gives the camera format of a TIFF file.
    static let rawInTIFF = FormatRule(
        [.dng, .arw], .tiff, reads: .fullFile, check: tiffFormat)
    static let rw2 = FormatRule(
        .rw2, [0x49, 0x49, 0x55, 0x00, 0x18, 0x00, 0x00, 0x00, 0x88, 0xE7, 0x74, 0xD8])
    static let tif = FormatRule(.tif, .any([.tiff, [0x4D, 0x4D, 0x00, 0x2A]]))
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

    /// An ISO media file, such as MP4 or HEIC. The brand says which.
    static func brand(_ brand: String) -> Signature {
        .text("ftyp" + brand, at: 4)
    }

    /// A RIFF file of a type.
    static func riff(_ type: String) -> Signature {
        .all(["RIFF", .text(type, at: 8)])
    }
}
