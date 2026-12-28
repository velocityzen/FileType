import Bytes

/// A PNG file, which can be an animated PNG.
///
/// The file is a list of chunks. In an animated PNG, the chunk `acTL` comes before the first chunk
/// with pixels, `IDAT`. So the first of these two chunks decides the kind.
enum PNG: FileFormat, CaseIterable {
    case animated
    case still

    /// The signature of a PNG file. The line breaks in it show whether a program changed the file
    /// like a text.
    static let signature: Signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]
    static let reads = FileTypeDataRequirement.fullFile

    /// Returns the kind of a PNG file.
    ///
    /// This function reads only the headers of the chunks. If the file ends in the middle of a
    /// chunk, the function can still find the kind.
    ///
    /// - Parameter file: The file to read.
    /// - Returns: The kind, or `nil` if the file has neither of the two chunks before a damaged
    ///   part.
    static func kinds(in file: ByteSection) -> Result<PNG?, ByteReaderError> {
        file.chunks(layout: .png, from: 8, canEndEarly: true) { chunk in
            chunk.name == "acTL" || chunk.name == "IDAT"
        }
        .map { chunks in
            switch chunks.last?.name {
                case "acTL": .animated
                case "IDAT": .still
                default: nil
            }
        }
    }
}
