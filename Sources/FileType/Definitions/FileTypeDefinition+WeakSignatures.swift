extension FileTypeDefinition {
    /// Types with a signature that files of other types can match by accident.
    ///
    /// Some of these signatures are short. Others are far from the start of the file, where another
    /// format can have any data.
    @ArrayBuilder<FileTypeDefinition> static var weakSignatures: [FileTypeDefinition] {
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
        // Such a file can also have the extension ps or mpeg
        FileTypeDefinition(.mpg, ext: "mpg", mime: "video/MP1S") {
            [0x00, 0x00, 0x01, 0xBA]
            Bits(0x21, mask: 0xF1, at: 4)
        }
        // Such a file can also have the extension m2p, vob or sub
        FileTypeDefinition(.mpg, ext: "mpg", mime: "video/MP2P") {
            [0x00, 0x00, 0x01, 0xBA]
            Bits(0x44, mask: 0xC4, at: 4)
        }
        FileTypeDefinition(.j2c, ext: "j2c", mime: "image/j2c") { [0xFF, 0x4F, 0xFF, 0x51] }
        FileTypeDefinition(.jxl, ext: "jxl", mime: "image/jxl") {
            AnyOf {
                // Other files can start with the same two bytes, so this excludes very short files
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
        // The next two bytes are the number of images, which is 1 to 255. A resource file of the
        // classic Mac OS can start with the same four bytes, but zero comes after them.
        FileTypeDefinition(.ico, ext: "ico", mime: "image/x-icon") {
            [0x00, 0x00, 0x01, 0x00]
            Byte(1...0xFF, at: 4)
            Byte(0...0, at: 5)
        }
        FileTypeDefinition(.cur, ext: "cur", mime: "image/x-icon") {
            [0x00, 0x00, 0x02, 0x00]
            Byte(1...0xFF, at: 4)
            Byte(0...0, at: 5)
        }
        FileTypeDefinition(.icc, ext: "icc", mime: "application/vnd.iccprofile") {
            Text("acsp", at: 36)
        }
        FileTypeDefinition(.ace, ext: "ace", mime: "application/x-ace-compressed") {
            Text("**ACE**", at: 7)
        }
        FileTypeDefinition(.s3m, ext: "s3m", mime: "audio/x-s3m") { Text("SCRM", at: 44) }
        FileTypeDefinition(.mts, ext: "mts", mime: "video/mp2t") {
            AnyOf {
                // Each packet has 188 bytes and starts with the same byte
                AllOf {
                    Text("G", at: 0)
                    Text("G", at: 188)
                    Text("G", at: 376)
                }
                // On a Blu-ray disc, each packet has four more bytes in front
                AllOf {
                    Text("G", at: 4)
                    Text("G", at: 196)
                    Text("G", at: 388)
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
        // The old tar format has no signature, but the first header has a checksum
        FileTypeDefinition(tar, check: .tarChecksum) { Size(512 ... .max) }
    }
}
