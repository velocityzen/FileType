extension FileTypeDefinition {
    /// MP3 audio. Audio that starts late after an ID3 header also has this type.
    static let mp3 = FileType(type: .mp3, ext: "mp3", mime: "audio/mpeg")

    /// Audio files and music modules.
    @ArrayBuilder<FileTypeDefinition> static var audio: [FileTypeDefinition] {
        FileTypeDefinition(.flac, ext: "flac", mime: "audio/x-flac") { "fLaC" }
        FileTypeDefinition(.wav, ext: "wav", mime: "audio/vnd.wave") {
            Text("WAVE", at: 8)
            AnyOf {
                "RIFF"
                // Files that can be larger than 4 GB have one of these names
                "RF64"
                "BW64"
            }
        }
        // Some images and other audio formats also start with FORM
        FileTypeDefinition(.aif, ext: "aif", mime: "audio/aiff") {
            "FORM"
            AnyOf {
                Text("AIFF", at: 8)
                Text("AIFC", at: 8)
            }
        }
        FileTypeDefinition(.ac3, ext: "ac3", mime: "audio/vnd.dolby.dd-raw") { [0x0B, 0x77] }
        FileTypeDefinition(.amr, ext: "amr", mime: "audio/amr") { "#!AMR" }
        FileTypeDefinition(.ape, ext: "ape", mime: "audio/ape") {
            "MAC "
            // The version, which is smaller than 8,192
            Byte(0...0x1F, at: 5)
        }
        // The next three types have no registered MIME type
        FileTypeDefinition(.caf, ext: "caf", mime: "audio/x-caf") {
            "caff"
            Binary([0x00, 0x01], at: 4)
            Text("desc", at: 8)
        }
        FileTypeDefinition(.dff, ext: "dff", mime: "audio/x-dff") {
            "FRM8"
            Text("DSD ", at: 12)
        }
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

    /// Audio and video in an Ogg file. The codec of the first stream decides the type.
    @ArrayBuilder<FileTypeDefinition> static var oggFiles: [FileTypeDefinition] {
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

    /// MPEG audio without a container. Only a few bits identify these types.
    @ArrayBuilder<FileTypeDefinition> static var mpegAudio: [FileTypeDefinition] {
        FileTypeDefinition(.aac, ext: "aac", mime: "audio/aac") {
            [0xFF]
            Bits(0xF0, mask: 0xF6, at: 1)
            Size(minimumMPEGAudioSize ... .max)
        }
        FileTypeDefinition(mp3) {
            .mpegAudio(secondByte: 0xE2...0xE3, 0xF2...0xF3, 0xFA...0xFB)
        }
        FileTypeDefinition(.mp2, ext: "mp2", mime: "audio/mpeg") {
            .mpegAudio(secondByte: 0xE4...0xE5, 0xF4...0xF5, 0xFC...0xFD)
        }
        // The last range does not include 0xFE, because a UTF-16 text can start with 0xFF 0xFE
        FileTypeDefinition(.mp1, ext: "mp1", mime: "audio/mpeg") {
            .mpegAudio(secondByte: 0xE6...0xE7, 0xF6...0xF7, 0xFF...0xFF)
        }
    }
}

extension Signature {
    /// An Ogg file with the given codec in its first stream.
    ///
    /// - Parameter codec: The text at the start of the first packet.
    fileprivate static func ogg(_ codec: String) -> Signature {
        .all(["OggS", .text(codec, at: 28)])
    }

    /// The header of an MPEG audio frame.
    ///
    /// All bits of the first byte are set. The second byte has the version and the layer. The third
    /// byte has the bit rate and the sample rate.
    ///
    /// - Parameter ranges: The possible values of the second byte. There is one range for each of
    ///   the versions 2.5, 2 and 1.
    fileprivate static func mpegAudio(secondByte ranges: ClosedRange<UInt8>...) -> Signature {
        .all([
            [0xFF],
            .any(ranges.map { .byte($0, at: 1) }),
            // The highest value of the bit rate and of the sample rate is not valid
            .any((0x0...0xE).map { .byte($0 << 4...$0 << 4 | 0xB, at: 2) }),
            .size(minimumMPEGAudioSize ... .max),
        ])
    }
}

/// The size of the smallest file, in bytes, that can be MPEG audio.
///
/// The few bits of an MPEG audio header also occur in other files. This limit excludes very short
/// files that match by accident.
private let minimumMPEGAudioSize = 18
