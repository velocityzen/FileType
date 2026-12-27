extension FormatRule {
    /// The rules for video.
    @ListBuilder<FormatRule> static var video: [FormatRule] {
        FormatRule(reads: .prefix(matroskaHeaderSize), check: matroskaFormat) {
            [0x1A, 0x45, 0xDF, 0xA3]
        } types: {
            FileType(type: .webm, ext: "webm", mime: "video/webm")
            FileType(type: .mkv, ext: "mkv", mime: "video/x-matroska")
        }
        FormatRule(.avi, ext: "avi", mime: "video/vnd.avi") { .riff("AVI") }
        FormatRule(.asf, ext: "asf", mime: "application/vnd.ms-asf") {
            [0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11, 0xA6, 0xD9]
        }
        FormatRule(.flv, ext: "flv", mime: "video/x-flv") { "FLV\u{01}" }
        FormatRule(.mj2, ext: "mj2", mime: "image/mj2") { .jpeg2000("mjp2") }
        FormatRule(.mxf, ext: "mxf", mime: "application/mxf") {
            [
                0x06, 0x0E, 0x2B, 0x34, 0x02, 0x05, 0x01, 0x01, 0x0D, 0x01, 0x02, 0x01, 0x01, 0x02,
            ]
        }
        FormatRule(.rm, ext: "rm", mime: "application/vnd.rn-realmedia") { ".RMF" }
        FormatRule(.swf, ext: "swf", mime: "application/x-shockwave-flash") {
            AnyOf {
                "CWS"
                "FWS"
            }
        }
    }
}
