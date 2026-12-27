import Bytes

/// The limit on the bytes to search. One gigabyte takes less than a second, and larger files are
/// not drawings.
private let searchLimit = 1024 * 1024 * 1024
/// The offset where the search starts. The private data is never in the first lines of the file.
private let searchStart = 1_350
/// The start of the names of the private data.
private let privateDataName = Array("AIPrivateData".utf8)

/// Recognizes a PDF file that Adobe Illustrator can edit.
///
/// Illustrator keeps its own data in the file, under names that start with `AIPrivateData`. They
/// can be anywhere, so this searches the whole file.
func illustratorFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.limited(to: searchLimit)
        .section(from: searchStart)
        .flatMap { $0.firstOffset(of: privateDataName) }
        .map { offset in offset.map { _ in .ai } }
}
