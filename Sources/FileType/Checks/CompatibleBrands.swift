import Bytes

/// The number of bytes at the start of an ISO media file to search for its brands.
///
/// This is enough for 60 brands. Files have fewer than 10.
let brandListSize = 256

/// Returns the type of an image in an ISO media file, if the library does not know its main brand.
///
/// After the main brand comes a list of other brands with which the file is compatible. One of them
/// can show that the file is an image. The result is `nil` if none does, or if the main brand is
/// that of a video.
func imageType(ofUnknownBrand file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.decode(at: 0, upTo: brandListSize) { start in
        guard let mainBrand = start.name(at: 8), !videoBrands.contains(mainBrand),
            let size = start.integer(UInt32.self, at: 0, order: .bigEndian)
        else {
            return nil
        }
        var brands: Set<ChunkName> = []
        // This is a loop because a closure cannot capture the span
        for offset in stride(from: 16, to: min(Int(clamping: size), start.byteCount), by: 4) {
            if let brand = start.name(at: offset) {
                brands.insert(brand)
            }
        }
        // An AVIF image also has the general brands of HEIF
        if !brands.isDisjoint(with: avifBrands) {
            return .avif
        }
        return brands.isDisjoint(with: heifBrands) ? nil : .heic
    }
}

/// The brands of images and image sequences in the format AVIF.
private let avifBrands: Set<ChunkName> = ["avif", "avis"]

/// The brands of images and image sequences in the format HEIF, with any codec.
private let heifBrands: Set<ChunkName> = [
    "heic", "heix", "heim", "heis", "hevc", "hevx", "hevm", "hevs", "mif1", "msf1", "miaf",
]

/// The usual main brands of videos that do not have a definition of their own.
///
/// Such a file can also contain an image, for example its cover, and list the brand of the image.
private let videoBrands: Set<ChunkName> = [
    "isom", "iso2", "iso3", "iso4", "iso5", "iso6", "iso7", "iso8", "iso9", "isoa", "isob", "isoc",
    "mp41", "mp42", "mp71", "avc1", "hvc1", "av01", "dash", "msdh", "cmfc", "cmf2", "MSNV", "XAVC",
]
