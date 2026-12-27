import Bytes

/// Tells an animated PNG from a still one.
///
/// The chunk with the animation is always before the first chunk with pixels. This reads only the
/// names of the chunks, and it does not need the pixels.
func pngFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    let isDecisive = { (name: ChunkName) in name == "acTL" || name == "IDAT" }
    return unfold(from: 8, until: isDecisive) { offset in
        file.decode(at: offset, upTo: 8) { header in
            guard let length = header.integer(UInt32.self, at: 0, order: .bigEndian),
                let name = header.name(at: 4)
            else {
                return nil
            }
            // The content can be longer than the rest of the file. The limit makes sure that the sum
            // is not too large for a device with 32 bits.
            let content = min(Int(clamping: length), file.size)
            // A checksum of four bytes follows the content
            return (value: name, next: offset + 8 + content + 4)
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
