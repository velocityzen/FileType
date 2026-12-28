extension FileTypeExtension {
    /// The file extensions that files of the type usually have, without a dot.
    ///
    /// The first one is the ``canonicalFileExtension``:
    ///
    /// ```swift
    /// FileTypeExtension.jpg.fileExtensions  // ["jpg", "jpeg", "jpe", "jfif"]
    /// FileTypeExtension.png.fileExtensions  // ["png"]
    /// ```
    ///
    /// Several types can have the same extension. For example, a file with the extension `ogg` can
    /// contain Vorbis, Opus, FLAC or Speex audio. To find all types for an extension, call
    /// ``FileType/all(forFileExtension:)``.
    public var fileExtensions: [String] {
        [canonicalFileExtension] + otherFileExtensions
    }

    /// The usual file extensions of the type, without the canonical one.
    private var otherFileExtensions: [String] {
        switch self {
            // Images
            case .apng: ["png"]
            case .avif: ["avifs"]
            case .bmp: ["dib"]
            case .eps: ["epsf", "epsi"]
            case .heic: ["heif", "hif", "heics", "heifs"]
            case .j2c: ["j2k", "jpc"]
            case .jpg: ["jpeg", "jpe", "jfif"]
            case .jpx: ["jpf"]
            case .jxr: ["wdp", "hdp"]
            case .psd: ["psb"]
            case .tif: ["tiff"]

            // Audio
            case .aac: ["adts"]
            case .aif: ["aiff", "aifc"]
            case .m4a: ["m4r"]
            case .mid: ["midi", "kar"]
            case .mp2: ["m2a", "mpa"]
            case .mp3: ["mpga"]
            case .oga, .opus, .spx: ["ogg"]
            case .ogg: ["oga"]
            case .wav: ["wave", "bwf", "rf64"]
            case .wma: ["asf"]

            // Video
            case .mkv: ["mka", "mks", "mk3d"]
            case .mov: ["qt"]
            case .mp4: ["m4v", "mpg4"]
            case .mpg: ["mpeg", "mpe", "m1v", "m2v", "m2p", "vob"]
            case .mts: ["m2ts", "ts", "m2t"]
            case .rm: ["rmvb", "ra"]
            case .threeg2: ["3gp2"]
            case .threegp: ["3gpp"]
            case .wmv: ["asf"]

            // Documents, texts and data
            case .cfb: ["doc", "dot", "xls", "xlt", "ppt", "pot", "pps", "msi", "msg"]
            case .dcm: ["dicom"]
            case .icc: ["icm"]
            case .ics: ["ical", "ifb"]
            case .m3u: ["m3u8"]
            case .mobi: ["azw", "azw3", "prc"]
            case .pcap: ["cap"]
            case .pgp: ["asc"]
            case .sql: ["sqlite3", "db", "db3"]
            case .ttc: ["otc"]
            case .vcf: ["vcard"]
            case .vsdx: ["vstx", "vssx"]

            // Archives and programs
            case .ar: ["a"]
            case .bz2: ["tbz", "tbz2"]
            case .elf: ["so", "o"]
            case .exe: ["dll", "sys"]
            case .gz: ["gzip", "tgz"]
            case .lz: ["tlz"]
            case .lzh: ["lha"]
            case .macho: ["dylib", "o"]
            case .xz: ["txz"]
            case .zst: ["zstd", "tzst"]
            default: []
        }
    }
}

extension FileType {
    /// Returns the file types that a file extension can mean.
    ///
    /// This function does not read a file. The name of a file can be wrong, so call
    /// ``read(from:matching:)-(URL,_)`` if you need to be sure. Use this function to choose files
    /// before you open them:
    ///
    /// ```swift
    /// let types = FileType.all(forFileExtension: url.pathExtension)
    /// let isMusic = types.contains { $0.mimeGroup == .audio }
    /// ```
    ///
    /// Several types can have the same extension:
    ///
    /// ```swift
    /// FileType.all(forFileExtension: "jpeg").map(\.type)  // [.jpg]
    /// FileType.all(forFileExtension: ".OGG").map(\.type)  // [.ogg, .oga, .opus, .spx]
    /// ```
    ///
    /// - Parameter fileExtension: The file extension. Uppercase letters and a dot at the start make
    ///   no difference.
    /// - Returns: The file types. Those with this ``ext`` come first. The array is empty if the
    ///   library does not know the extension.
    public static func all(forFileExtension fileExtension: String) -> [FileType] {
        let name = fileExtension.hasPrefix(".") ? fileExtension.dropFirst() : fileExtension[...]
        return typesByFileExtension[name.lowercased()] ?? []
    }

    /// The file types for each extension in lowercase letters.
    private static let typesByFileExtension: [String: [FileType]] = {
        let canonical = all.map { (ext: $0.ext, type: $0) }
        let others = all.flatMap { type in
            type.type.fileExtensions.dropFirst().map { (ext: $0, type: type) }
        }
        return Dictionary(grouping: canonical + others) { $0.ext.lowercased() }
            .mapValues { $0.map(\.type) }
    }()
}
