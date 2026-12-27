import Bytes

extension FormatRule {
    /// The rules for programs, and for the files of an operating system.
    @ListBuilder<FormatRule> static var programs: [FormatRule] {
        FormatRule(.exe, ext: "exe", mime: "application/x-msdownload", signature: "MZ")
        FormatRule(.elf, ext: "elf", mime: "application/x-elf", signature: "\u{7F}ELF")
        FormatRule(
            .macho,
            ext: "macho",
            mime: "application/x-mach-binary",
            signature: .any([
                [0xFE, 0xED, 0xFA, 0xCE], [0xFE, 0xED, 0xFA, 0xCF],
                [0xCE, 0xFA, 0xED, 0xFE], [0xCF, 0xFA, 0xED, 0xFE],
                // Java classes start with the same four bytes. In a program for several processors,
                // the number of processors follows, and it is small.
                .all([
                    [0xCA, 0xFE, 0xBA, 0xBE], .bytes([0x00, 0x00, 0x00], at: 4),
                    .byte(1...30, at: 7),
                ]),
            ])
        )
        FormatRule(.wasm, ext: "wasm", mime: "application/wasm", signature: "\0asm")
        // This library made the MIME type
        FormatRule(
            .ali,
            ext: "alias",
            mime: "application/x.apple.alias",
            signature: "book\0\0\0\0mark\0\0\0\0"
        )
        FormatRule(
            .dat,
            ext: "dat",
            mime: "application/x-ft-windows-registry-hive",
            signature: "regf"
        )
        // This library made the MIME type
        FormatRule(
            .lnk,
            ext: "lnk",
            mime: "application/x.ms.shortcut",
            signature: [
                0x4C, 0x00, 0x00, 0x00, 0x01, 0x14, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xC0, 0x00,
                0x00, 0x00, 0x00, 0x00, 0x00, 0x46,
            ]
        )
        FormatRule(.nes, ext: "nes", mime: "application/x-nintendo-nes-rom", signature: "NES\u{1A}")
        FormatRule(
            .reg,
            ext: "reg",
            mime: "application/x-ms-regedit",
            signature: .any([
                "REGEDIT4\n", "REGEDIT4\r\n",
                .registryVersion5(lineBreak: "\n"), .registryVersion5(lineBreak: "\r\n"),
            ])
        )
    }
}

extension Signature {
    /// An export of the registry of Windows, in the format since Windows 2000.
    fileprivate static func registryVersion5(lineBreak: String) -> Signature {
        let title = "Windows Registry Editor Version 5.00" + lineBreak
        return .bytes([0xFF, 0xFE] + utf16(title, .littleEndian), at: 0)
    }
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
