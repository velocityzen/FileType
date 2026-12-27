extension FormatRule {
    /// The rules for audio, and for music that a tracker plays.
    @ListBuilder<FormatRule> static var audio: [FormatRule] {
        FormatRule(.flac, ext: "flac", mime: "audio/x-flac", signature: "fLaC")
        FormatRule(.wav, ext: "wav", mime: "audio/vnd.wave", signature: .riff("WAVE"))
        FormatRule(.aif, ext: "aif", mime: "audio/aiff", signature: "FORM")
        FormatRule(.ac3, ext: "ac3", mime: "audio/vnd.dolby.dd-raw", signature: [0x0B, 0x77])
        FormatRule(.amr, ext: "amr", mime: "audio/amr", signature: "#!AMR")
        FormatRule(.ape, ext: "ape", mime: "audio/ape", signature: "MAC ")
        // This MIME type is not a standard
        FormatRule(.dsf, ext: "dsf", mime: "audio/x-dsf", signature: "DSD ")
        FormatRule(.it, ext: "it", mime: "audio/x-it", signature: "IMPM")
        FormatRule(.mid, ext: "mid", mime: "audio/midi", signature: "MThd")
        FormatRule(.mpc, ext: "mpc", mime: "audio/x-musepack", signature: .any(["MP+", "MPCK"]))
        FormatRule(.qcp, ext: "qcp", mime: "audio/qcelp", signature: .riff("QLCM"))
        FormatRule(.voc, ext: "voc", mime: "audio/x-voc", signature: "Creative Voice File")
        FormatRule(.wv, ext: "wv", mime: "audio/wavpack", signature: "wvpk")
        FormatRule(.xm, ext: "xm", mime: "audio/x-xm", signature: "Extended Module:")
    }

    /// The rules for audio and video in an Ogg file. The codec of the first stream gives the type.
    @ListBuilder<FormatRule> static var oggFiles: [FormatRule] {
        FormatRule(.opus, ext: "opus", mime: "audio/opus", signature: .ogg("OpusHead"))
        FormatRule(
            .ogv,
            ext: "ogv",
            mime: "video/ogg",
            signature: .all(["OggS", .bytes([0x80], at: 28), .text("theora", at: 29)])
        )
        FormatRule(.ogm, ext: "ogm", mime: "video/ogg", signature: .ogg("\u{01}video\u{00}"))
        FormatRule(.oga, ext: "oga", mime: "audio/ogg", signature: .ogg("\u{7F}FLAC"))
        FormatRule(.spx, ext: "spx", mime: "audio/ogg", signature: .ogg("Speex  "))
        FormatRule(.ogg, ext: "ogg", mime: "audio/ogg", signature: .ogg("\u{01}vorbis"))
        FormatRule(.ogx, ext: "ogx", mime: "application/ogg", signature: "OggS")
    }

    /// The rules for MPEG audio without a container. Only a few bits identify it.
    @ListBuilder<FormatRule> static var mpegAudio: [FormatRule] {
        FormatRule(.aac, ext: "aac", mime: "audio/aac", signature: .mpegAudio(0xF0, mask: 0xF6))
        FormatRule(.mp3, ext: "mp3", mime: "audio/mpeg", signature: .mpegAudio(0xE2, mask: 0xE6))
        FormatRule(.mp2, ext: "mp2", mime: "audio/mpeg", signature: .mpegAudio(0xE4, mask: 0xE6))
        FormatRule(.mp1, ext: "mp1", mime: "audio/mpeg", signature: .mpegAudio(0xE6, mask: 0xE6))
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
