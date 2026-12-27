import BytesReader

/// Tells an animated PNG from a still one.
///
/// The chunk with the animation is always before the first chunk with pixels. This reads only the
/// names of the chunks, and it does not need the pixels.
func pngFormat(_ file: ByteSection) -> Result<Format?, ReadError> {
    let isDecisive = { (name: ChunkName) in name == "acTL" || name == "IDAT" }
    return unfold(from: 8, until: isDecisive) { offset in
        file.decode(at: offset, upTo: 8) { header in
            guard let length = header.integer(UInt32.self, at: 0, .big),
                let name = header.name(at: 4)
            else {
                return nil
            }
            // A checksum of four bytes follows the content
            return (value: name, next: offset + 8 + Int(length) + 4)
        }
    }
    .map { names in
        switch names.last {
            case "acTL": .apng
            case "IDAT": .png
            default: nil
        }
    }
}
