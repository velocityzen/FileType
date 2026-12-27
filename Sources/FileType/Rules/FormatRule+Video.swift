/// The rules for video, for streams and for their subtitles.
extension FormatRule {
    static let asf = FormatRule(
        .asf, [0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11, 0xA6, 0xD9])
    static let avi = FormatRule(.avi, .riff("AVI"))
    static let flv = FormatRule(.flv, "FLV\u{01}")
    static let matroska = FormatRule(
        [.webm, .mkv], [0x1A, 0x45, 0xDF, 0xA3],
        reads: .prefix(matroskaHeaderSize), check: matroskaFormat)
    static let mxf = FormatRule(
        .mxf,
        [
            0x06, 0x0E, 0x2B, 0x34, 0x02, 0x05, 0x01, 0x01, 0x0D, 0x01, 0x02, 0x01, 0x01, 0x02,
        ])
    static let rm = FormatRule(.rm, ".RMF")
    static let swf = FormatRule(.swf, .any(["CWS", "FWS"]))

    // Video in a file with a brand

    static let f4p = FormatRule(.f4p, .brand("F4P"))
    static let f4v = FormatRule(.f4v, .brand("F4V"))
    static let m4p = FormatRule(.m4p, .brand("M4P"))
    static let m4v = FormatRule(.m4v, .brand("M4V"))
    static let mj2 = FormatRule(.mj2, .jpeg2000("mjp2"))
    static let mov = FormatRule(.mov, .brand("qt"))
    /// A QuickTime file that starts with another part than its brand.
    static let movWithoutBrand = FormatRule(
        .mov, .any(["free", "mdat", "moov", "wide"].map { .text($0, at: 4) }))
    static let mp4 = FormatRule(.mp4, .brand(""))
    static let threeg2 = FormatRule(.threeg2, .brand("3g2"))
    static let threegp = FormatRule(.threegp, .brand("3g"))

    // Video in an Ogg file

    static let ogm = FormatRule(.ogm, .ogg("\u{01}video\u{00}"))
    static let ogv = FormatRule(
        .ogv, .all(["OggS", .bytes([0x80], at: 28), .text("theora", at: 29)]))
    static let ogx = FormatRule(.ogx, "OggS")

    // MPEG video and its streams

    static let mp1s = FormatRule(
        .mp1s, .all([[0x00, 0x00, 0x01, 0xBA], .bits(0x21, mask: 0xF1, at: 4)]))
    static let mp2p = FormatRule(
        .mp2p, .all([[0x00, 0x00, 0x01, 0xBA], .bits(0x44, mask: 0xC4, at: 4)]))
    static let mpg = FormatRule(
        .mpg, .any([[0x00, 0x00, 0x01, 0xBA], [0x00, 0x00, 0x01, 0xB3]]))
    static let mts = FormatRule(
        .mts,
        .any([
            // The packets have 188 bytes, and each starts with the same byte
            .all([.text("G", at: 0), .text("G", at: 188)]),
            // Blu-ray discs have four more bytes before each packet
            .all([.text("G", at: 4), .text("G", at: 196)]),
        ]))

    // Text files for streams

    static let manifest = FormatRule(
        [.m3u, .mpd, .ism], .textFile, reads: .prefix(manifestStartSize), check: manifestFormat)
    static let vtt = FormatRule(
        .vtt,
        .any([
            .all(["WEBVTT", .size(6...6)]),
            "WEBVTT\n", "WEBVTT\r", "WEBVTT\t", "WEBVTT ", "WEBVTT\0",
        ]))
}

extension Signature {
    /// A text file that starts with white space, a tag, a `#`, or the mark of an encoding.
    fileprivate static let textFile: Signature = .any([
        "<", "#", " ", .byte(0x09...0x0D, at: 0), [0xEF, 0xBB, 0xBF], [0xFF, 0xFE], [0xFE, 0xFF],
    ])
}
