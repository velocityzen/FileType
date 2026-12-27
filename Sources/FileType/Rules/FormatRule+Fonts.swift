/// The rules for fonts.
extension FormatRule {
    static let eot = FormatRule(
        .eot,
        .all([
            .text("LP", at: 34),
            .any([
                .bytes([0x00, 0x00, 0x01], at: 8), .bytes([0x01, 0x00, 0x02], at: 8),
                .bytes([0x02, 0x00, 0x02], at: 8),
            ]),
        ]))
    static let otf = FormatRule(.otf, "OTTO\0")
    static let ttc = FormatRule(.ttc, "ttcf")
    static let ttf = FormatRule(.ttf, [0x00, 0x01, 0x00, 0x00, 0x00])
    static let woff = FormatRule(.woff, .all(["wOFF", .font(at: 4)]))
    static let woff2 = FormatRule(.woff2, .all(["wOF2", .font(at: 4)]))
}

extension Signature {
    /// The start of a TrueType or an OpenType font.
    fileprivate static func font(at offset: Int) -> Signature {
        .any([.bytes([0x00, 0x01, 0x00, 0x00], at: offset), .text("OTTO", at: offset)])
    }
}
