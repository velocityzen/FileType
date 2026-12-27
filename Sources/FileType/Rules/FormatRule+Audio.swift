/// The rules for audio and for music that a tracker plays.
extension FormatRule {
    static let ac3 = FormatRule(.ac3, [0x0B, 0x77])
    static let aif = FormatRule(.aif, "FORM")
    static let amr = FormatRule(.amr, "#!AMR")
    static let ape = FormatRule(.ape, "MAC ")
    static let dsf = FormatRule(.dsf, "DSD ")
    static let flac = FormatRule(.flac, "fLaC")
    static let it = FormatRule(.it, "IMPM")
    static let mid = FormatRule(.mid, "MThd")
    static let mpc = FormatRule(.mpc, "MP+")
    static let mpcVersion8 = FormatRule(.mpc, "MPCK")
    static let qcp = FormatRule(.qcp, .riff("QLCM"))
    static let s3m = FormatRule(.s3m, .text("SCRM", at: 44))
    static let voc = FormatRule(.voc, "Creative Voice File")
    static let wav = FormatRule(.wav, .riff("WAVE"))
    static let wv = FormatRule(.wv, "wvpk")
    static let xm = FormatRule(.xm, "Extended Module:")

    // Audio in a file with a brand

    static let f4a = FormatRule(.f4a, .brand("F4A"))
    static let f4b = FormatRule(.f4b, .brand("F4B"))
    static let m4a = FormatRule(.m4a, .brand("M4A"))
    static let m4b = FormatRule(.m4b, .brand("M4B"))

    // Audio in an Ogg file

    static let oga = FormatRule(.oga, .ogg("\u{7F}FLAC"))
    static let ogg = FormatRule(.ogg, .ogg("\u{01}vorbis"))
    static let opus = FormatRule(.opus, .ogg("OpusHead"))
    static let spx = FormatRule(.spx, .ogg("Speex  "))

    // MPEG audio without a container

    static let aac = FormatRule(.aac, .mpegAudio(0xF0, mask: 0xF6))
    static let mp1 = FormatRule(.mp1, .mpegAudio(0xE6, mask: 0xE6))
    static let mp2 = FormatRule(.mp2, .mpegAudio(0xE4, mask: 0xE6))
    static let mp3 = FormatRule(.mp3, .mpegAudio(0xE2, mask: 0xE6))
}

extension Signature {
    /// An Ogg file whose first stream has a codec.
    static func ogg(_ codec: String) -> Signature {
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
