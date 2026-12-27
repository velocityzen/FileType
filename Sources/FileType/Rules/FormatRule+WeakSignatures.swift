extension FormatRule {
    /// The rules for types that are easy to find by mistake.
    ///
    /// Their signatures are short, or far from the start of the file. A tar file has only a
    /// checksum.
    @ListBuilder<FormatRule> static var weakSignatures: [FormatRule] {
        FormatRule(
            .lzh,
            ext: "lzh",
            mime: "application/x-lzh-compressed",
            signature: .any(
                [
                    "-lh0-", "-lh1-", "-lh2-", "-lh3-", "-lh4-", "-lh5-", "-lh6-", "-lh7-", "-lhd-",
                    "-lzs-", "-lz4-", "-lz5-",
                ].map { .text($0, at: 2) }
            )
        )
        // The extension can also be ps or mpeg
        FormatRule(
            .mpg,
            ext: "mpg",
            mime: "video/MP1S",
            signature: .all([[0x00, 0x00, 0x01, 0xBA], .bits(0x21, mask: 0xF1, at: 4)])
        )
        // The extension can also be m2p, vob or sub
        FormatRule(
            .mpg,
            ext: "mpg",
            mime: "video/MP2P",
            signature: .all([[0x00, 0x00, 0x01, 0xBA], .bits(0x44, mask: 0xC4, at: 4)])
        )
        FormatRule(.j2c, ext: "j2c", mime: "image/j2c", signature: [0xFF, 0x4F, 0xFF, 0x51])
        FormatRule(
            .jxl,
            ext: "jxl",
            mime: "image/jxl",
            signature: .any([
                // Two bytes also occur in other files, so a very short file does not count
                .all([[0xFF, 0x0A], .size(24 ... .max)]),
                [0x00, 0x00, 0x00, 0x0C, 0x4A, 0x58, 0x4C, 0x20, 0x0D, 0x0A, 0x87, 0x0A],
            ])
        )
        FormatRule(
            .mpg,
            ext: "mpg",
            mime: "video/mpeg",
            signature: .any([[0x00, 0x00, 0x01, 0xBA], [0x00, 0x00, 0x01, 0xB3]])
        )
        FormatRule(.ico, ext: "ico", mime: "image/x-icon", signature: [0x00, 0x00, 0x01, 0x00])
        FormatRule(.cur, ext: "cur", mime: "image/x-icon", signature: [0x00, 0x00, 0x02, 0x00])
        FormatRule(
            .icc,
            ext: "icc",
            mime: "application/vnd.iccprofile",
            signature: .text("acsp", at: 36)
        )
        FormatRule(
            .ace,
            ext: "ace",
            mime: "application/x-ace-compressed",
            signature: .text("**ACE**", at: 7)
        )
        FormatRule(.s3m, ext: "s3m", mime: "audio/x-s3m", signature: .text("SCRM", at: 44))
        FormatRule(
            .mts,
            ext: "mts",
            mime: "video/mp2t",
            signature: .any([
                // The packets have 188 bytes, and each starts with the same byte
                .all([.text("G", at: 0), .text("G", at: 188)]),
                // Blu-ray discs have four more bytes before each packet
                .all([.text("G", at: 4), .text("G", at: 196)]),
            ])
        )
        FormatRule(
            .mobi,
            ext: "mobi",
            mime: "application/x-mobipocket-ebook",
            signature: .text("BOOKMOBI", at: 60)
        )
        FormatRule(.dcm, ext: "dcm", mime: "application/dicom", signature: .text("DICM", at: 128))
        FormatRule(
            .eot,
            ext: "eot",
            mime: "application/vnd.ms-fontobject",
            signature: .all([
                .text("LP", at: 34),
                .any([
                    .bytes([0x00, 0x00, 0x01], at: 8), .bytes([0x01, 0x00, 0x02], at: 8),
                    .bytes([0x02, 0x00, 0x02], at: 8),
                ]),
            ])
        )
        // A tar file has no signature, but its first header has a checksum
        FormatRule(signature: .size(512 ... .max), reads: .prefix(tarHeaderSize), check: tarFormat)
        {
            FileType(type: .tar, ext: "tar", mime: "application/x-tar")
        }
    }
}
