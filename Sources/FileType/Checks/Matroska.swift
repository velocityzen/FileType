import Bytes

/// The number of bytes at the start of the file in which the document type can be.
let matroskaHeaderSize = 4_096

/// Tells WebM from the other Matroska files, by the document type in the header.
func matroskaFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.section(at: 0, count: min(matroskaHeaderSize, file.size)).flatMap { header in
        // Two bytes name the element, one has its size, and the text follows
        header.firstOffset(of: [0x42, 0x82]).flatMapFound { element in
            header.decode(at: element + 3, upTo: 4) { text in
                switch text.name(at: 0) {
                    case "webm": .webm
                    // The complete text is `matroska`
                    case "matr": .mkv
                    default: nil
                }
            }
        }
    }
}
