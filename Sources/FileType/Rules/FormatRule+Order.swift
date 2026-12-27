extension FormatRule {
    /// All rules, in the order in which they look at a file. The first rule that matches wins.
    ///
    /// The order is important where two rules match the same file:
    ///
    /// - A rule for a format comes before the rule for its container. For example, ``opus`` is
    ///   before ``ogx``, and ``rawInTIFF`` is before ``tif``.
    /// - A long signature comes before a short one, for example ``jls`` before ``jpg``.
    /// - The rules with weak signatures come last. Only a few bits identify MPEG audio.
    static let all: [FormatRule] = [
        .bmp, .ac3, .dmg, .exe, .eps, .ps, .compress, .cpio, .arj, .jls, .jpg, .avro, .rm, .drc,
        .jxr, .gz, .bz2, .mpc, .gif, .flif, .psd, .mpcVersion8, .aif, .swf, .icns, .elf,
        .epsWithPreview, .zst, .pst, .parquet, .ttc, .macho, .lz4, .dat, .sav,

        // ZIP archives
        .zipContent, .zip,

        // Ogg files
        .opus, .ogv, .ogm, .oga, .spx, .ogg, .ogx,

        // ISO media files
        .avif, .heif, .heifSequence, .heic, .heicSequence, .mov, .m4v, .m4p, .m4b, .m4a, .f4v,
        .f4p, .f4a, .f4b, .cr3, .threeg2, .threegp, .mp4,

        .mid, .woff, .woff2, .pcap, .dsf, .lz, .flac, .bpg, .wv, .ai, .pdf, .wasm,

        // TIFF files
        .cr2, .nef, .dng, .rawInTIFF, .arw, .tif,

        .ape, .matroska,

        // RIFF files
        .webp, .avi, .wav, .qcp,

        .sql, .nes, .crx, .cab, .rpm, .otf, .amr, .rtf, .flv, .it, .lzh, .mp1s, .mp2p, .chm, .xz,
        .dwg, .reg,

        // Text files
        .manifest, .vtt, .xml, .vcf, .ics,

        .sevenz, .rar, .stl, .ble, .deb, .ar, .png, .arr, .glb, .movWithoutBrand, .orf, .xcf, .rw2,
        .asf, .ktx, .mie, .shp,

        // JPEG 2000 and JPEG XL
        .j2c, .jp2, .jpx, .jpm, .mj2, .jxl,

        // Short signatures, signatures far from the start, and checksums
        .mpg, .ttf, .ico, .cur, .cfb, .icc, .ace, .asar, .raf, .xm, .pgp, .voc, .indd, .mxf, .s3m,
        .mts, .mobi, .dcm, .lnk, .fbx, .ali, .eot, .tar, .skp, .regVersion5, .jmp,

        // MPEG audio without a container
        .aac, .mp3, .mp2, .mp1,
    ]

    /// The number of bytes at the start of a file that decide about all signatures.
    static let longestSignature = all.map(\.signature.length).max() ?? 0
}
