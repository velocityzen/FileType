import Bytes
import Foundation

/// The limit on the size of the header, in bytes.
///
/// The header has about 270 bytes for each file in the archive, so this is enough for about 30,000
/// files. The largest one in the apps that we looked at has 1.8 MB for 6,700 files. The limit is
/// there because the size comes from the file and four bytes are a weak signature. Without it, a
/// file of another format could make this read many megabytes.
private let maximumHeaderSize = 8 * 1024 * 1024

/// The JSON at the start of an asar archive.
private struct AsarHeader: Decodable {
    /// Only the presence of the files is important, and not what they are.
    struct Files: Decodable {}
    let files: Files
}

/// Recognizes an asar archive by the list of files in its header.
func asarFormat(_ file: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    file.integer(UInt32.self, at: 12, order: .littleEndian).flatMap { size in
        guard size <= maximumHeaderSize else {
            return .success(nil)
        }
        return file.read(at: 16, count: Int(size)).map { json in
            (try? JSONDecoder().decode(AsarHeader.self, from: Data(json))).map { _ in .asar }
        }
    }
}
