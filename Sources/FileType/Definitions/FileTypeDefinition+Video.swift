extension FileTypeDefinition {
    /// Video files, except those in an ISO media file or an Ogg file.
    @ArrayBuilder<FileTypeDefinition> static var video: [FileTypeDefinition] {
        FileTypeDefinition(.webm, ext: "webm", mime: "video/webm", check: .webMDocument) {
            Matroska.signature
        }
        // A video usually also has audio, so it comes first
        FileTypeDefinition(Matroska.self) {
            Kind(.video, .other) { FileType(type: .mkv, ext: "mkv", mime: "video/x-matroska") }
            Kind(.audio) { FileType(type: .mka, ext: "mka", mime: "audio/x-matroska") }
        }
        FileTypeDefinition(.avi, ext: "avi", mime: "video/vnd.avi") { .riff("AVI") }
        // A video usually also has audio, so it comes first
        FileTypeDefinition(ASF.self) {
            Kind(.video) { FileType(type: .wmv, ext: "wmv", mime: "video/x-ms-wmv") }
            Kind(.audio) { FileType(type: .wma, ext: "wma", mime: "audio/x-ms-wma") }
        }
        FileTypeDefinition(.asf, ext: "asf", mime: "application/vnd.ms-asf") { ASF.signature }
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
                // With LZMA compression. The usual settings of LZMA come after the two sizes.
                AllOf {
                    "ZWS"
                    Binary([0x5D, 0x00], at: 12)
                }
            }
        }
    }
}
