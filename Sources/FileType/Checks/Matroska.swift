import Bytes

/// The number of bytes at the start of a file to search for the document type.
let matroskaHeaderSize = 4_096

/// Returns the type of a Matroska file, which can be WebM.
///
/// The document type in the header is the text `webm` or `matroska`.
func matroskaType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.section(at: 0, count: min(matroskaHeaderSize, file.size)).flatMap { header in
        // The element starts with two bytes for its name and one byte for its size
        header.firstOffset(of: [0x42, 0x82]).flatMapFound { element in
            header.decode(at: element + 3, upTo: 4) { text in
                switch text.name(at: 0) {
                    case "webm": .webm
                    // The first four letters of `matroska`
                    case "matr": .mkv
                    default: nil
                }
            }
        }
    }
}
