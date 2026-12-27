import BytesReader
import Foundation

/// The limit on the size of the header, in bytes.
///
/// The header describes each file in the archive with about 100 bytes, so this is enough for about
/// 80,000 files. The size comes from the file, and four bytes are a weak signature. Without a limit,
/// a file of another format could make this read many megabytes.
private let maximumHeaderSize = 8 * 1024 * 1024

/// The JSON at the start of an asar archive.
private struct AsarHeader: Decodable {
    /// Only the presence of the files is important, and not what they are.
    struct Files: Decodable {}
    let files: Files
}

/// Recognizes an asar archive by the list of files in its header.
func asarFormat(_ file: ByteSection) -> Result<Format?, ReadError> {
    file.integer(UInt32.self, at: 12, .little).flatMap { size in
        guard size <= maximumHeaderSize else {
            return .success(nil)
        }
        return file.read(at: 16, count: Int(size)).map { json in
            (try? JSONDecoder().decode(AsarHeader.self, from: json)).map { _ in .asar }
        }
    }
}
