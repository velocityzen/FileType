extension FormatRule {
    /// The rules for documents, books and mail.
    @ListBuilder<FormatRule> static var documents: [FormatRule] {
        // A PDF file with the private data of Adobe Illustrator
        FormatRule(reads: .fullFile, check: illustratorFormat) {
            "%PDF"
        } types: {
            FileType(type: .ai, ext: "ai", mime: "application/postscript")
        }
        FormatRule(.pdf, ext: "pdf", mime: "application/pdf") { "%PDF" }
        FormatRule(.eps, ext: "eps", mime: "application/eps") {
            AnyOf {
                AllOf {
                    "%!PS-Adobe-"
                    Text(" EPSF-", at: 14)
                }
                // A preview image can be in front of the text
                [0xC5, 0xD0, 0xD3, 0xC6]
            }
        }
        FormatRule(.ps, ext: "ps", mime: "application/postscript") { "%!" }
        FormatRule(.rtf, ext: "rtf", mime: "application/rtf") { "{\\rtf" }
        FormatRule(.cfb, ext: "cfb", mime: "application/x-cfb") {
            [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1]
        }
        FormatRule(.chm, ext: "chm", mime: "application/vnd.ms-htmlhelp") { "ITSF" }
        FormatRule(.indd, ext: "indd", mime: "application/x-indesign") {
            [
                0x06, 0x06, 0xED, 0xF5, 0xD8, 0x1D, 0x46, 0xE5, 0xBD, 0x31, 0xEF, 0xE7, 0xFE, 0x74,
                0xB7, 0x1D,
            ]
        }
        FormatRule(.pgp, ext: "pgp", mime: "application/pgp-encrypted") {
            "-----BEGIN PGP MESSAGE-----"
        }
        FormatRule(.pst, ext: "pst", mime: "application/vnd.ms-outlook") { "!BDN" }
    }

    /// The rules for text files that programs read, such as subtitles and lists of streams.
    @ListBuilder<FormatRule> static var textFiles: [FormatRule] {
        FormatRule(reads: .prefix(manifestStartSize), check: manifestFormat) {
            .textFile
        } types: {
            FileType(type: .m3u, ext: "m3u", mime: "application/vnd.apple.mpegurl")
            FileType(type: .mpd, ext: "mpd", mime: "video/vnd.mpeg.dash.mpd")
            FileType(type: .ism, ext: "ism", mime: "application/vnd.ms-sstr+xml")
        }
        FormatRule(.vtt, ext: "vtt", mime: "text/vtt") {
            AnyOf {
                AllOf {
                    "WEBVTT"
                    Size(6...6)
                }
                "WEBVTT\n"
                "WEBVTT\r"
                "WEBVTT\t"
                "WEBVTT "
                "WEBVTT\0"
            }
        }
        FormatRule(.xml, ext: "xml", mime: "application/xml") {
            AnyOf {
                "<?xml "
                [0xEF, 0xBB, 0xBF, 0x3C, 0x3F, 0x78, 0x6D, 0x6C]
                Binary([0xFE, 0xFF] + utf16("<?xml", .bigEndian), at: 0)
                Binary([0xFF, 0xFE] + utf16("<?xml", .littleEndian), at: 0)
            }
        }
        FormatRule(.vcf, ext: "vcf", mime: "text/vcard") { "BEGIN:VCARD" }
        FormatRule(.ics, ext: "ics", mime: "text/calendar") { "BEGIN:VCALENDAR" }
    }
}

extension Signature {
    /// A text file that starts with white space, a tag, a `#`, or the mark of an encoding.
    fileprivate static let textFile: Signature = .any([
        "<", "#", " ", .byte(0x09...0x0D, at: 0), [0xEF, 0xBB, 0xBF], [0xFF, 0xFE], [0xFE, 0xFF],
    ])
}
