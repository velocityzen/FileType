import Bytes

/// Tells an animated PNG from a still one.
///
/// The chunk with the animation is always before the first chunk with pixels. This reads only the
/// headers of the chunks. It does not need the pixels, so the file can end in the middle of them.
func pngFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.chunks(layout: .png, from: 8, canEndEarly: true) { chunk in
        chunk.name == "acTL" || chunk.name == "IDAT"
    }
    .map { chunks in
        switch chunks.last?.name {
            case "acTL": .apng
            case "IDAT": .png
            default: nil
        }
    }
}
