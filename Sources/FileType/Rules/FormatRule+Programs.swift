import Bytes

/// The rules for programs, and for the files of an operating system.
extension FormatRule {
    static let ali = FormatRule(.ali, "book\0\0\0\0mark\0\0\0\0")
    static let dat = FormatRule(.dat, "regf")
    static let elf = FormatRule(.elf, "\u{7F}ELF")
    static let exe = FormatRule(.exe, "MZ")
    static let lnk = FormatRule(
        .lnk,
        [
            0x4C, 0x00, 0x00, 0x00, 0x01, 0x14, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xC0, 0x00,
            0x00, 0x00, 0x00, 0x00, 0x00, 0x46,
        ])
    static let macho = FormatRule(
        .macho,
        .any([
            [0xFE, 0xED, 0xFA, 0xCE], [0xFE, 0xED, 0xFA, 0xCF],
            [0xCE, 0xFA, 0xED, 0xFE], [0xCF, 0xFA, 0xED, 0xFE],
            // Java classes start with the same four bytes. In a program for several processors,
            // the number of processors follows, and it is small.
            .all([
                [0xCA, 0xFE, 0xBA, 0xBE], .bytes([0x00, 0x00, 0x00], at: 4), .byte(1...30, at: 7),
            ]),
        ]))
    static let nes = FormatRule(.nes, "NES\u{1A}")
    static let reg = FormatRule(.reg, .any(["REGEDIT4\n", "REGEDIT4\r\n"]))
    static let regVersion5 = FormatRule(
        .reg,
        .any(
            ["\n", "\r\n"].map { lineBreak in
                .bytes(
                    [0xFF, 0xFE]
                        + utf16("Windows Registry Editor Version 5.00" + lineBreak, .littleEndian),
                    at: 0)
            }))
    static let wasm = FormatRule(.wasm, "\0asm")
}

/// Returns the bytes of a text in UTF-16.
func utf16(_ text: String, _ order: ByteOrder) -> [UInt8] {
    text.utf16.flatMap { unit in
        let (high, low) = (UInt8(unit >> 8), UInt8(unit & 0xFF))
        return switch order {
            case .bigEndian: [high, low]
            case .littleEndian: [low, high]
        }
    }
}
