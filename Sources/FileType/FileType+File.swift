import Bytes
import FPBracket
import Foundation

// The caller can look at an error without an import of the package that defines it
@_exported import enum Bytes.ByteReaderError

extension FileType {
    /// Finds the type of the file at a URL.
    ///
    /// This reads only the parts of the file that decide about its type, so a large file does not
    /// take more memory than a small one. Most types need the first 4 KB. A ZIP archive also needs
    /// its end, and a PDF is searched to its end.
    ///
    /// ```swift
    /// switch FileType.read(from: url) {
    ///     case .success(let type?): print(type.mime)
    ///     case .success(nil): print("The type is not known")
    ///     case .failure(let error): print(error.localizedDescription)
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - url: The URL of a file on this device. Symbolic links are followed.
    ///   - groups: The MIME groups to look for. The default looks for all types.
    /// - Returns: The type, or `nil` if the library does not know it. The result is
    ///   ``ByteReaderError/unreadable(_:code:)`` if there is no such file, or if it cannot be read.
    public static func read(
        from url: URL,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, ByteReaderError> {
        // The path of a web address can also be the path of a file on this device
        guard url.isFileURL else {
            return .failure(.unreadable("it is not the URL of a file"))
        }
        let withFile = ByteReader.file(at: url.path(percentEncoded: false))
        return withFile { reader in type(of: reader, matching: groups) }
    }

    /// Finds the type of an open file.
    ///
    /// This always looks at the file from its start. It does not use the offset of the handle, and
    /// it does not change it.
    ///
    /// - Parameters:
    ///   - fileHandle: An open handle that permits reading. The caller closes it.
    ///   - groups: The MIME groups to look for. The default looks for all types.
    /// - Returns: The type, or `nil` if the library does not know it. The result is
    ///   ``ByteReaderError/unreadable(_:code:)`` if the handle belongs to something else
    ///   than a file, such as a pipe, or if the file cannot be read.
    public static func read(
        from fileHandle: FileHandle,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, ByteReaderError> {
        ByteReader.file(descriptor: fileHandle.fileDescriptor)
            .flatMap { reader in type(of: reader, matching: groups) }
    }

    private static func type(
        of reader: ByteReader,
        matching groups: [FileTypeMIMEGroup]?
    ) -> Result<FileType?, ByteReaderError> {
        (groups.map(FileTypeDefinition.definitions(for:)) ?? FileTypeDefinition.all)
            .type(of: ByteSection(reader))
    }
}
