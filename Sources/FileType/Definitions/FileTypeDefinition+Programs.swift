import Bytes

extension FileTypeDefinition {
    /// Programs, and files that belong to an operating system.
    @ArrayBuilder<FileTypeDefinition> static var programs: [FileTypeDefinition] {
        FileTypeDefinition(.exe, ext: "exe", mime: "application/x-msdownload") {
            "MZ"
            AnyOf {
                // The size of the last page, which has 512 bytes at most, and the number of pages
                AllOf {
                    Byte(0...1, at: 3)
                    Signature.isNotZero(at: 4)
                }
                // The offset of the header for Windows. Linux kernels have only this field.
                AllOf {
                    Signature.isNotZero(at: 60)
                    Binary([0x00, 0x00], at: 62)
                }
            }
        }
        FileTypeDefinition(.elf, ext: "elf", mime: "application/x-elf") { "\u{7F}ELF" }
        FileTypeDefinition(.macho, ext: "macho", mime: "application/x-mach-binary") {
            AnyOf {
                [0xFE, 0xED, 0xFA, 0xCE]
                [0xFE, 0xED, 0xFA, 0xCF]
                [0xCE, 0xFA, 0xED, 0xFE]
                [0xCF, 0xFA, 0xED, 0xFE]
                // A program for several processors. Java classes start with the same four bytes. In
                // a program, the number of processors follows, and it is small.
                AllOf {
                    [0xCA, 0xFE, 0xBA, 0xBE]
                    Binary([0x00, 0x00, 0x00], at: 4)
                    Byte(1...30, at: 7)
                }
            }
        }
        FileTypeDefinition(.class, ext: "class", mime: "application/java-vm") {
            [0xCA, 0xFE, 0xBA, 0xBE]
            // The version of Java, which starts at 45
            Binary([0x00], at: 6)
            Byte(45...0xFF, at: 7)
        }
        FileTypeDefinition(.wasm, ext: "wasm", mime: "application/wasm") { "\0asm" }
        // This MIME type is not registered. It comes from this library.
        FileTypeDefinition(.ali, ext: "alias", mime: "application/x.apple.alias") {
            "book\0\0\0\0mark\0\0\0\0"
        }
        FileTypeDefinition(.dat, ext: "dat", mime: "application/x-ft-windows-registry-hive") {
            "regf"
        }
        // This MIME type is not registered. It comes from this library.
        FileTypeDefinition(.lnk, ext: "lnk", mime: "application/x.ms.shortcut") {
            [
                0x4C, 0x00, 0x00, 0x00, 0x01, 0x14, 0x02, 0x00, 0x00, 0x00, 0x00, 0x00, 0xC0, 0x00,
                0x00, 0x00, 0x00, 0x00, 0x00, 0x46,
            ]
        }
        FileTypeDefinition(.nes, ext: "nes", mime: "application/x-nintendo-nes-rom") { "NES\u{1A}" }
        FileTypeDefinition(.reg, ext: "reg", mime: "application/x-ms-regedit") {
            AnyOf {
                "REGEDIT4\n"
                "REGEDIT4\r\n"
                Signature.registryVersion5(lineBreak: "\n")
                Signature.registryVersion5(lineBreak: "\r\n")
            }
        }
    }
}

extension Signature {
    /// The number of 16 bits at an offset is not zero.
    fileprivate static func isNotZero(at offset: Int) -> Signature {
        .any([.byte(1...0xFF, at: offset), .byte(1...0xFF, at: offset + 1)])
    }

    /// An export of the Windows Registry in the format of Windows 2000 and later.
    fileprivate static func registryVersion5(lineBreak: String) -> Signature {
        let title = "Windows Registry Editor Version 5.00" + lineBreak
        return .bytes([0xFF, 0xFE] + utf16Bytes(of: title, order: .littleEndian), at: 0)
    }
}

/// Returns a text as UTF-16 bytes, without a byte order mark.
func utf16Bytes(of text: String, order: ByteOrder) -> [UInt8] {
    text.utf16.flatMap { unit in
        let (high, low) = (UInt8(unit >> 8), UInt8(unit & 0xFF))
        return switch order {
            case .bigEndian: [high, low]
            case .littleEndian: [low, high]
        }
    }
}
