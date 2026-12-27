extension FileTypeDefinition {
    /// The definitions for types that are easy to find by mistake.
    ///
    /// Their signatures are short, or far from the start of the file. A tar file has only a
    /// checksum.
    @ListBuilder<FileTypeDefinition> static var weakSignatures: [FileTypeDefinition] {
        FileTypeDefinition(.lzh, ext: "lzh", mime: "application/x-lzh-compressed") {
            AnyOf {
                for method in [
                    "lh0", "lh1", "lh2", "lh3", "lh4", "lh5", "lh6", "lh7", "lhd", "lzs", "lz4",
                    "lz5",
                ] {
                    Text("-\(method)-", at: 2)
                }
            }
        }
        // The extension can also be ps or mpeg
        FileTypeDefinition(.mpg, ext: "mpg", mime: "video/MP1S") {
            [0x00, 0x00, 0x01, 0xBA]
            Bits(0x21, mask: 0xF1, at: 4)
        }
        // The extension can also be m2p, vob or sub
        FileTypeDefinition(.mpg, ext: "mpg", mime: "video/MP2P") {
            [0x00, 0x00, 0x01, 0xBA]
            Bits(0x44, mask: 0xC4, at: 4)
        }
        FileTypeDefinition(.j2c, ext: "j2c", mime: "image/j2c") { [0xFF, 0x4F, 0xFF, 0x51] }
        FileTypeDefinition(.jxl, ext: "jxl", mime: "image/jxl") {
            AnyOf {
                // Two bytes also occur in other files, so a very short file does not count
                AllOf {
                    [0xFF, 0x0A]
                    Size(24 ... .max)
                }
                [0x00, 0x00, 0x00, 0x0C, 0x4A, 0x58, 0x4C, 0x20, 0x0D, 0x0A, 0x87, 0x0A]
            }
        }
        FileTypeDefinition(.mpg, ext: "mpg", mime: "video/mpeg") {
            AnyOf {
                [0x00, 0x00, 0x01, 0xBA]
                [0x00, 0x00, 0x01, 0xB3]
            }
        }
        FileTypeDefinition(.ico, ext: "ico", mime: "image/x-icon") { [0x00, 0x00, 0x01, 0x00] }
        FileTypeDefinition(.cur, ext: "cur", mime: "image/x-icon") { [0x00, 0x00, 0x02, 0x00] }
        FileTypeDefinition(.icc, ext: "icc", mime: "application/vnd.iccprofile") {
            Text("acsp", at: 36)
        }
        FileTypeDefinition(.ace, ext: "ace", mime: "application/x-ace-compressed") {
            Text("**ACE**", at: 7)
        }
        FileTypeDefinition(.s3m, ext: "s3m", mime: "audio/x-s3m") { Text("SCRM", at: 44) }
        FileTypeDefinition(.mts, ext: "mts", mime: "video/mp2t") {
            AnyOf {
                // The packets have 188 bytes, and each starts with the same byte
                AllOf {
                    Text("G", at: 0)
                    Text("G", at: 188)
                }
                // Blu-ray discs have four more bytes before each packet
                AllOf {
                    Text("G", at: 4)
                    Text("G", at: 196)
                }
            }
        }
        FileTypeDefinition(.mobi, ext: "mobi", mime: "application/x-mobipocket-ebook") {
            Text("BOOKMOBI", at: 60)
        }
        FileTypeDefinition(.dcm, ext: "dcm", mime: "application/dicom") { Text("DICM", at: 128) }
        FileTypeDefinition(.eot, ext: "eot", mime: "application/vnd.ms-fontobject") {
            Text("LP", at: 34)
            AnyOf {
                Binary([0x00, 0x00, 0x01], at: 8)
                Binary([0x01, 0x00, 0x02], at: 8)
                Binary([0x02, 0x00, 0x02], at: 8)
            }
        }
        // A tar file has no signature, but its first header has a checksum
        FileTypeDefinition(reads: .prefix(tarHeaderSize), check: tarFormat) {
            Size(512 ... .max)
        } types: {
            FileType(type: .tar, ext: "tar", mime: "application/x-tar")
        }
    }
}
