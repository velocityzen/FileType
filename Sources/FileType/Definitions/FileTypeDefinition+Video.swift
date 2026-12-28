extension FileTypeDefinition {
    /// Video files, except those in an ISO media file or an Ogg file.
    @ArrayBuilder<FileTypeDefinition> static var video: [FileTypeDefinition] {
        FileTypeDefinition(reads: .prefix(matroskaHeaderSize), check: webMType(of:)) {
            .matroska
        } types: {
            FileType(type: .webm, ext: "webm", mime: "video/webm")
        }
        // The container Matroska is the same for audio and video. Only its tracks show the
        // difference.
        FileTypeDefinition(reads: .fullFile, check: matroskaType(of:)) {
            .matroska
        } types: {
            FileType(type: .mka, ext: "mka", mime: "audio/x-matroska")
            FileType(type: .mkv, ext: "mkv", mime: "video/x-matroska")
        }
        FileTypeDefinition(.avi, ext: "avi", mime: "video/vnd.avi") { .riff("AVI") }
        // The container ASF is the same for audio and video. Only its streams show the difference.
        FileTypeDefinition(reads: .fullFile, check: asfType(of:)) {
            .asf
        } types: {
            FileType(type: .wma, ext: "wma", mime: "audio/x-ms-wma")
            FileType(type: .wmv, ext: "wmv", mime: "video/x-ms-wmv")
        }
        FileTypeDefinition(.asf, ext: "asf", mime: "application/vnd.ms-asf") { .asf }
        FileTypeDefinition(.flv, ext: "flv", mime: "video/x-flv") { "FLV\u{01}" }
        FileTypeDefinition(.mj2, ext: "mj2", mime: "image/mj2") { .jpeg2000("mjp2") }
        FileTypeDefinition(.mxf, ext: "mxf", mime: "application/mxf") {
            [
                0x06, 0x0E, 0x2B, 0x34, 0x02, 0x05, 0x01, 0x01, 0x0D, 0x01, 0x02, 0x01, 0x01, 0x02,
            ]
        }
        FileTypeDefinition(.rm, ext: "rm", mime: "application/vnd.rn-realmedia") { ".RMF" }
        FileTypeDefinition(.swf, ext: "swf", mime: "application/x-shockwave-flash") {
            AnyOf {
                "CWS"
                "FWS"
            }
        }
    }
}

extension Signature {
    /// A Matroska or WebM file.
    fileprivate static let matroska: Signature = [0x1A, 0x45, 0xDF, 0xA3]

    /// An Advanced Systems Format (ASF) file.
    fileprivate static let asf: Signature = [
        0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11, 0xA6, 0xD9,
    ]
}
