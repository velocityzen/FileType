import Bytes

/// A brand with which an ISO media file is compatible.
///
/// The library does not know the main brand of the file. After the main brand comes a list of other
/// brands, and one of them can show that the file is an image.
struct CompatibleBrand: FileFormat {
    /// The code of the brand.
    let name: ChunkName

    static let signature: Signature = .text("ftyp", at: 4)
    static let reads = FileTypeDataRequirement.prefix(brandListSize)

    /// Returns the compatible brands of a file, or none if its main brand is that of a video.
    static func kinds(in file: ByteSection) -> Result<Set<CompatibleBrand>, ByteReaderError> {
        file.decode(at: 0, upTo: brandListSize) { start in
            guard let mainBrand = start.name(at: 8), !videoBrands.contains(mainBrand),
                let size = start.integer(UInt32.self, at: 0, order: .bigEndian)
            else {
                return []
            }
            var brands: Set<CompatibleBrand> = []
            // This is a loop because a closure cannot capture the span
            for offset in stride(from: 16, to: min(Int(clamping: size), start.byteCount), by: 4) {
                if let brand = start.name(at: offset) {
                    brands.insert(CompatibleBrand(name: brand))
                }
            }
            return brands
        }
    }
}

extension Kind<CompatibleBrand> {
    /// Creates a line for files that are compatible with one of the given brands.
    init(brands: ChunkName..., type: () -> FileType) {
        self.init(alternatives: brands.map(CompatibleBrand.init(name:)), type: type())
    }
}

/// The number of bytes at the start of an ISO media file to search for its brands.
///
/// This is enough for 60 brands. Files have fewer than 10.
private let brandListSize = 256

/// The usual main brands of videos that do not have a definition of their own.
///
/// Such a file can also contain an image, for example its cover, and list the brand of the image.
private let videoBrands: Set<ChunkName> = [
    "isom", "iso2", "iso3", "iso4", "iso5", "iso6", "iso7", "iso8", "iso9", "isoa", "isob", "isoc",
    "mp41", "mp42", "mp71", "avc1", "hvc1", "av01", "dash", "msdh", "cmfc", "cmf2", "MSNV", "XAVC",
]
