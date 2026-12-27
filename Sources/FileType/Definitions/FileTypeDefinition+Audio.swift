extension FileTypeDefinition {
    /// The definitions for audio, and for music that a tracker plays.
    @ListBuilder<FileTypeDefinition> static var audio: [FileTypeDefinition] {
        FileTypeDefinition(.flac, ext: "flac", mime: "audio/x-flac") { "fLaC" }
        FileTypeDefinition(.wav, ext: "wav", mime: "audio/vnd.wave") { .riff("WAVE") }
        FileTypeDefinition(.aif, ext: "aif", mime: "audio/aiff") { "FORM" }
        FileTypeDefinition(.ac3, ext: "ac3", mime: "audio/vnd.dolby.dd-raw") { [0x0B, 0x77] }
        FileTypeDefinition(.amr, ext: "amr", mime: "audio/amr") { "#!AMR" }
        FileTypeDefinition(.ape, ext: "ape", mime: "audio/ape") { "MAC " }
        // This MIME type is not a standard
        FileTypeDefinition(.dsf, ext: "dsf", mime: "audio/x-dsf") { "DSD " }
        FileTypeDefinition(.it, ext: "it", mime: "audio/x-it") { "IMPM" }
        FileTypeDefinition(.mid, ext: "mid", mime: "audio/midi") { "MThd" }
        FileTypeDefinition(.mpc, ext: "mpc", mime: "audio/x-musepack") {
            AnyOf {
                "MP+"
                "MPCK"
            }
        }
        FileTypeDefinition(.qcp, ext: "qcp", mime: "audio/qcelp") { .riff("QLCM") }
        FileTypeDefinition(.voc, ext: "voc", mime: "audio/x-voc") { "Creative Voice File" }
        FileTypeDefinition(.wv, ext: "wv", mime: "audio/wavpack") { "wvpk" }
        FileTypeDefinition(.xm, ext: "xm", mime: "audio/x-xm") { "Extended Module:" }
    }

    /// The definitions for audio and video in an Ogg file. The codec of the first stream gives the
    /// type.
    @ListBuilder<FileTypeDefinition> static var oggFiles: [FileTypeDefinition] {
        FileTypeDefinition(.opus, ext: "opus", mime: "audio/opus") { .ogg("OpusHead") }
        FileTypeDefinition(.ogv, ext: "ogv", mime: "video/ogg") {
            "OggS"
            Binary([0x80], at: 28)
            Text("theora", at: 29)
        }
        FileTypeDefinition(.ogm, ext: "ogm", mime: "video/ogg") { .ogg("\u{01}video\u{00}") }
        FileTypeDefinition(.oga, ext: "oga", mime: "audio/ogg") { .ogg("\u{7F}FLAC") }
        FileTypeDefinition(.spx, ext: "spx", mime: "audio/ogg") { .ogg("Speex  ") }
        FileTypeDefinition(.ogg, ext: "ogg", mime: "audio/ogg") { .ogg("\u{01}vorbis") }
        FileTypeDefinition(.ogx, ext: "ogx", mime: "application/ogg") { "OggS" }
    }

    /// The definitions for MPEG audio without a container. Only a few bits identify it.
    @ListBuilder<FileTypeDefinition> static var mpegAudio: [FileTypeDefinition] {
        FileTypeDefinition(.aac, ext: "aac", mime: "audio/aac") { .mpegAudio(0xF0, mask: 0xF6) }
        FileTypeDefinition(.mp3, ext: "mp3", mime: "audio/mpeg") { .mpegAudio(0xE2, mask: 0xE6) }
        FileTypeDefinition(.mp2, ext: "mp2", mime: "audio/mpeg") { .mpegAudio(0xE4, mask: 0xE6) }
        FileTypeDefinition(.mp1, ext: "mp1", mime: "audio/mpeg") { .mpegAudio(0xE6, mask: 0xE6) }
    }
}

extension Signature {
    /// An Ogg file whose first stream has a codec.
    fileprivate static func ogg(_ codec: String) -> Signature {
        .all(["OggS", .text(codec, at: 28)])
    }

    /// The header of an MPEG audio frame. All bits of its first byte are set, and the second byte
    /// has the layer.
    ///
    /// These few bits also occur in other files, so a very short file does not count.
    fileprivate static func mpegAudio(_ layer: UInt8, mask: UInt8) -> Signature {
        .all([[0xFF], .bits(layer, mask: mask, at: 1), .size(18 ... .max)])
    }
}
