import Bytes
import Foundation

/// The largest header to read, in bytes.
///
/// The size of the header comes from the file, and the signature has only four bytes. Without a
/// limit, a file of another format can cause a read of many megabytes.
///
/// The header has about 270 bytes for each file in the archive, so the limit is enough for about
/// 30,000 files. The largest known header has 1.8 MB for 6,700 files.
private let maximumHeaderSize = 8 * 1024 * 1024

/// The JSON object at the start of an asar archive.
private struct AsarHeader: Decodable {
    /// The list of files. It has no properties, because only its presence is important.
    struct Files: Decodable {}
    let files: Files
}

/// Returns the type of a file that can be an asar archive.
///
/// An asar archive starts with a JSON header that contains a list of files.
func asarType(of file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.integer(UInt32.self, at: 12, order: .littleEndian).flatMap { size in
        guard size <= maximumHeaderSize else {
            return .success(nil)
        }
        return file.read(at: 16, count: Int(size)).map { json in
            (try? JSONDecoder().decode(AsarHeader.self, from: Data(json))).map { _ in .asar }
        }
    }
}
