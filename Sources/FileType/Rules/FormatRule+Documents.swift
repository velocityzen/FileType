/// The rules for documents, books, mail and other files with text.
extension FormatRule {
    /// A PDF file with the private data of Adobe Illustrator.
    static let ai = FormatRule([.ai], "%PDF", reads: .fullFile, check: illustratorFormat)
    static let cfb = FormatRule(.cfb, [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])
    static let chm = FormatRule(.chm, "ITSF")
    static let eps = FormatRule(.eps, .all(["%!PS-Adobe-", .text(" EPSF-", at: 14)]))
    /// An EPS file with a preview image in front of the text.
    static let epsWithPreview = FormatRule(.eps, [0xC5, 0xD0, 0xD3, 0xC6])
    static let ics = FormatRule(.ics, "BEGIN:VCALENDAR")
    static let indd = FormatRule(
        .indd,
        [
            0x06, 0x06, 0xED, 0xF5, 0xD8, 0x1D, 0x46, 0xE5, 0xBD, 0x31, 0xEF, 0xE7, 0xFE, 0x74,
            0xB7, 0x1D,
        ])
    static let mobi = FormatRule(.mobi, .text("BOOKMOBI", at: 60))
    static let pdf = FormatRule(.pdf, "%PDF")
    static let pgp = FormatRule(.pgp, "-----BEGIN PGP MESSAGE-----")
    static let ps = FormatRule(.ps, "%!")
    static let pst = FormatRule(.pst, "!BDN")
    static let rtf = FormatRule(.rtf, "{\\rtf")
    static let vcf = FormatRule(.vcf, "BEGIN:VCARD")
    static let xml = FormatRule(
        .xml,
        .any([
            "<?xml ",
            [0xEF, 0xBB, 0xBF, 0x3C, 0x3F, 0x78, 0x6D, 0x6C],
            .bytes([0xFE, 0xFF] + utf16("<?xml", .bigEndian), at: 0),
            .bytes([0xFF, 0xFE] + utf16("<?xml", .littleEndian), at: 0),
        ]))
}
