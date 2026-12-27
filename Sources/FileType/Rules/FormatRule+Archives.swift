/// The rules for archives, compressed files, disk images and packages.
extension FormatRule {
    static let ace = FormatRule(.ace, .text("**ACE**", at: 7))
    static let ar = FormatRule(.ar, "!<arch>")
    static let arj = FormatRule(.arj, [0x60, 0xEA])
    static let asar = FormatRule(
        [.asar], [0x04, 0x00, 0x00, 0x00], reads: .fullFile, check: asarFormat)
    static let bz2 = FormatRule(.bz2, "BZh")
    static let cab = FormatRule(.cab, .any(["MSCF", "ISc("]))
    static let compress = FormatRule(.Z, .any([[0x1F, 0xA0], [0x1F, 0x9D]]))
    static let cpio = FormatRule(
        .cpio, .any([.all([[0xC7, 0x71], .size(6 ... .max)]), "070707"]))
    static let crx = FormatRule(.crx, "Cr24")
    static let deb = FormatRule(.deb, .all(["!<arch>", .text("debian-binary", at: 8)]))
    static let dmg = FormatRule(.dmg, [0x78, 0x01])
    static let gz = FormatRule(.gz, [0x1F, 0x8B, 0x08])
    static let lz = FormatRule(.lz, "LZIP")
    static let lz4 = FormatRule(.lz4, [0x04, 0x22, 0x4D, 0x18])
    static let lzh = FormatRule(
        .lzh,
        .any(
            [
                "-lh0-", "-lh1-", "-lh2-", "-lh3-", "-lh4-", "-lh5-", "-lh6-", "-lh7-", "-lhd-",
                "-lzs-", "-lz4-", "-lz5-",
            ].map { .text($0, at: 2) }))
    static let rar = FormatRule(
        .rar,
        .any([
            [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x00], [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x01],
        ]))
    static let rpm = FormatRule(.rpm, [0xED, 0xAB, 0xEE, 0xDB])
    static let sevenz = FormatRule(.sevenz, [0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C])
    /// A tar file has no signature, but its first header has a checksum.
    static let tar = FormatRule(
        [.tar], .size(512 ... .max), reads: .prefix(tarHeaderSize), check: tarFormat)
    static let xz = FormatRule(.xz, [0xFD, 0x37, 0x7A, 0x58, 0x5A, 0x00])
    static let zip = FormatRule(.zip, .zip)
    /// The entries of a ZIP archive show that it is a document, a package or an app.
    static let zipContent = FormatRule(
        zipContentFormats, .zip, reads: .fullFile, check: zipFormat)
    static let zst = FormatRule(.zst, [0x28, 0xB5, 0x2F, 0xFD])
}

extension Signature {
    /// The headers that can be at the start of a ZIP archive.
    fileprivate static let zip: Signature = .all([
        "PK",
        .any([3, 5, 7].map { .bytes([$0], at: 2) }),
        .any([4, 6, 8].map { .bytes([$0], at: 3) }),
    ])
}
