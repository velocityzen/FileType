import Bytes

/// The number of bytes to search at most.
///
/// A search of one gigabyte takes less than a second. Larger files are not drawings.
private let searchLimit = 1024 * 1024 * 1024
/// The offset where the search starts. The private data is never in the first lines of a file.
private let searchStart = 1_350
/// The text that all names of private data start with.
private let privateDataName = Array("AIPrivateData".utf8)

extension Check {
    /// A test for Adobe Illustrator documents, which are PDF files.
    ///
    /// Illustrator adds its own data to the PDF file, under names that start with `AIPrivateData`.
    /// The data can be anywhere, so this check searches the whole file, up to the limit. If the data
    /// comes after the limit, the type is PDF.
    static let illustratorData = Check(reads: .fullFile) { file in
        file.limited(to: searchLimit)
            .section(from: searchStart)
            .flatMap { $0.firstOffset(of: privateDataName) }
            .map { $0 != nil }
    }
}
