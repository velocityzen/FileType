import Bytes

/// Returns the type of a PNG file, which can be an animated PNG.
///
/// A PNG file is a list of chunks. In an animated PNG, the chunk `acTL` comes before the first
/// chunk with pixels, `IDAT`. So the first of these two chunks decides the type.
///
/// This function reads only the headers of the chunks. If the file ends in the middle of a chunk,
/// the function can still find the type.
///
/// - Parameter file: The file to read. It must start with the signature of PNG.
/// - Returns: The type, or `nil` if the file has neither of the two chunks before a damaged part.
func pngType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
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
