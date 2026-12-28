extension FileTypeDefinition {
    /// Tar archives.
    static let tar = FileType(type: .tar, ext: "tar", mime: "application/x-tar")

    /// Tar archives with a signature.
    ///
    /// An archive starts with the name of its first file, and this name can look like the signature
    /// of any other type.
    @ArrayBuilder<FileTypeDefinition> static var tarArchives: [FileTypeDefinition] {
        FileTypeDefinition(reads: .prefix(tarHeaderSize), check: tarType(of:)) {
            Text("ustar", at: 257)
        } types: {
            tar
        }
    }

    /// Archives, compressed files, disk images and packages.
    @ArrayBuilder<FileTypeDefinition> static var archives: [FileTypeDefinition] {
        FileTypeDefinition(.gz, ext: "gz", mime: "application/gzip") { [0x1F, 0x8B, 0x08] }
        FileTypeDefinition(.bz2, ext: "bz2", mime: "application/x-bzip2") {
            "BZh"
            Byte(0x31...0x39, at: 3)
            AnyOf {
                Binary([0x31, 0x41, 0x59, 0x26, 0x53, 0x59], at: 4)
                // An empty file has only the end of the data
                Binary([0x17, 0x72, 0x45, 0x38, 0x50, 0x90], at: 4)
            }
        }
        FileTypeDefinition(.xz, ext: "xz", mime: "application/x-xz") {
            [0xFD, 0x37, 0x7A, 0x58, 0x5A, 0x00]
        }
        FileTypeDefinition(.zst, ext: "zst", mime: "application/zstd") { [0x28, 0xB5, 0x2F, 0xFD] }
        FileTypeDefinition(.sevenz, ext: "7z", mime: "application/x-7z-compressed") {
            [0x37, 0x7A, 0xBC, 0xAF, 0x27, 0x1C]
        }
        FileTypeDefinition(.rar, ext: "rar", mime: "application/x-rar-compressed") {
            AnyOf {
                [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x00]
                [0x52, 0x61, 0x72, 0x21, 0x1A, 0x07, 0x01]
            }
        }
        FileTypeDefinition(.deb, ext: "deb", mime: "application/x-deb") {
            "!<arch>"
            Text("debian-binary", at: 8)
        }
        FileTypeDefinition(.ar, ext: "ar", mime: "application/x-unix-archive") { "!<arch>" }
        FileTypeDefinition(.arj, ext: "arj", mime: "application/x-arj") {
            [0x60, 0xEA]
            // The header has 2,600 bytes at most
            Byte(0...0x0A, at: 3)
        }
        FileTypeDefinition(reads: .fullFile, check: asarType(of:)) {
            [0x04, 0x00, 0x00, 0x00]
        } types: {
            FileType(type: .asar, ext: "asar", mime: "application/x-asar")
        }
        FileTypeDefinition(.cab, ext: "cab", mime: "application/vnd.ms-cab-compressed") {
            AnyOf {
                "MSCF"
                "ISc("
            }
        }
        FileTypeDefinition(.Z, ext: "Z", mime: "application/x-compress") {
            AnyOf {
                [0x1F, 0xA0]
                [0x1F, 0x9D]
            }
        }
        FileTypeDefinition(.cpio, ext: "cpio", mime: "application/x-cpio") {
            AnyOf {
                AllOf {
                    [0xC7, 0x71]
                    Size(6 ... .max)
                }
                // The two newer variants of the format, and then the old one
                "070701"
                "070702"
                "070707"
            }
        }
        FileTypeDefinition(.crx, ext: "crx", mime: "application/x-google-chrome-extension") {
            "Cr24"
        }
        FileTypeDefinition(reads: .fullFile, check: diskImageType(of:)) {
            [0x78, 0x01]
        } types: {
            FileType(type: .dmg, ext: "dmg", mime: "application/x-apple-diskimage")
        }
        FileTypeDefinition(.lz, ext: "lz", mime: "application/x-lzip") { "LZIP" }
        FileTypeDefinition(.lz4, ext: "lz4", mime: "application/x-lz4") {
            [0x04, 0x22, 0x4D, 0x18]
        }
        FileTypeDefinition(.rpm, ext: "rpm", mime: "application/x-rpm") {
            [0xED, 0xAB, 0xEE, 0xDB]
        }
    }

    /// Images of optical discs. The bytes that identify them are at an offset of 32 KB.
    @ArrayBuilder<FileTypeDefinition> static var discImages: [FileTypeDefinition] {
        FileTypeDefinition(reads: .prefix(discImagePrefixLength), check: discImageType(of:)) {
            // The start of the file can contain anything, so this signature matches every file that
            // is not empty. A signature for the bytes at 32 KB makes every detection read that far.
            Size(1 ... .max)
        } types: {
            FileType(type: .iso, ext: "iso", mime: "application/x-iso9660-image")
        }
    }
}
