extension FormatRule {
    /// The rules for archives, compressed files, disk images and packages.
    @ListBuilder<FormatRule> static var archives: [FormatRule] {
        FormatRule(.gz, ext: "gz", mime: "application/gzip", signature: [0x1F, 0x8B, 0x08])
        FormatRule(.bz2, ext: "bz2", mime: "application/x-bzip2", signature: "BZh")
        FormatRule(
            .xz,
            ext: "xz",
            mime: "application/x-xz",
            signature: [0xFD, 0x37, 0x7A, 0x58, 0x5A, 0x00]
        )
        FormatRule(.zst, ext: "zst", mime: "application/zstd", signature: [0x28, 0xB5, 0x2F, 0xFD])
        FormatRule(
            .sevenz,
            ext: "7z",
            mime: "application/x-7z-compressed",
            signature: [0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C]
        )
        FormatRule(
            .rar,
            ext: "rar",
            mime: "application/x-rar-compressed",
            signature: .any([
                [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x00],
                [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x01],
            ])
        )
        FormatRule(
            .deb,
            ext: "deb",
            mime: "application/x-deb",
            signature: .all(["!<arch>", .text("debian-binary", at: 8)])
        )
        FormatRule(.ar, ext: "ar", mime: "application/x-unix-archive", signature: "!<arch>")
        FormatRule(.arj, ext: "arj", mime: "application/x-arj", signature: [0x60, 0xEA])
        FormatRule(signature: [0x04, 0x00, 0x00, 0x00], reads: .fullFile, check: asarFormat) {
            FileType(type: .asar, ext: "asar", mime: "application/x-asar")
        }
        FormatRule(
            .cab,
            ext: "cab",
            mime: "application/vnd.ms-cab-compressed",
            signature: .any(["MSCF", "ISc("])
        )
        FormatRule(
            .Z,
            ext: "Z",
            mime: "application/x-compress",
            signature: .any([[0x1F, 0xA0], [0x1F, 0x9D]])
        )
        FormatRule(
            .cpio,
            ext: "cpio",
            mime: "application/x-cpio",
            signature: .any([.all([[0xC7, 0x71], .size(6 ... .max)]), "070707"])
        )
        FormatRule(
            .crx,
            ext: "crx",
            mime: "application/x-google-chrome-extension",
            signature: "Cr24"
        )
        FormatRule(
            .dmg,
            ext: "dmg",
            mime: "application/x-apple-diskimage",
            signature: [0x78, 0x01]
        )
        FormatRule(.lz, ext: "lz", mime: "application/x-lzip", signature: "LZIP")
        FormatRule(
            .lz4,
            ext: "lz4",
            mime: "application/x-lz4",
            signature: [0x04, 0x22, 0x4D, 0x18]
        )
        FormatRule(
            .rpm,
            ext: "rpm",
            mime: "application/x-rpm",
            signature: [0xED, 0xAB, 0xEE, 0xDB]
        )
    }
}
