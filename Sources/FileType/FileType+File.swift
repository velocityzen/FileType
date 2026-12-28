import Bytes
import FPBracket
import Foundation

// With this export, code that handles an error does not need to import Bytes
@_exported import enum Bytes.ByteReaderError

extension FileType {
    /// Reads a file and returns its type.
    ///
    /// ```swift
    /// switch FileType.read(from: url) {
    ///     case .success(let fileType?): print(fileType.mime)
    ///     case .success(nil): print("The type is not known")
    ///     case .failure(let error): print(error.localizedDescription)
    /// }
    /// ```
    ///
    /// This function reads only the parts of the file that identify its type. A large file does not
    /// take more memory than a small one. For most types, these parts are in the first 4 KB. For a
    /// ZIP archive, the function also reads the list of entries at the end. It searches the
    /// first 1 GB of a PDF file, in parts of 1 MB at most.
    ///
    /// If you know what you are looking for, pass one or more MIME groups. The result is then `nil`
    /// if the type of the file is not in these groups. For such a file, the search is usually faster:
    ///
    /// ```swift
    /// let media = FileType.read(from: url, matching: [.audio, .video])
    /// ```
    ///
    /// The function returns when it has the result. If the file is on a slow disk or on a network
    /// volume, do not call the function on the main thread.
    ///
    /// - Parameters:
    ///   - url: The URL of a file on this device. The function follows symbolic links.
    ///   - groups: The MIME groups to look for, or `nil` to look for all types. If the array is
    ///     empty, the type is always `nil`.
    /// - Returns: The type, or `nil` if the library does not know it. If the file does not exist or
    ///   the system cannot read it, the result is the failure
    ///   ``ByteReaderError/unreadable(_:code:)``.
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

    /// Reads an open file and returns its type.
    ///
    /// Use this function if your code already opened the file. The function always starts at the
    /// first byte of the file. It ignores the current offset of the handle and does not change it,
    /// so you can continue to read where you were:
    ///
    /// ```swift
    /// let fileHandle = try FileHandle(forReadingFrom: url)
    /// defer { try? fileHandle.close() }
    ///
    /// let fileType = try FileType.read(from: fileHandle).get()
    /// ```
    ///
    /// Like ``read(from:matching:)-(URL,_)``, it reads only the parts that identify the type.
    ///
    /// - Parameters:
    ///   - fileHandle: A handle to a file that is open for reading. The function does not close it.
    ///   - groups: The MIME groups to look for, or `nil` to look for all types. If the array is
    ///     empty, the type is always `nil`.
    /// - Returns: The type, or `nil` if the library does not know it. If the handle does not belong
    ///   to a file, or the system cannot read the file, the result is the failure
    ///   ``ByteReaderError/unreadable(_:code:)``. For example, a pipe is not a file.
    public static func read(
        from fileHandle: FileHandle,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, ByteReaderError> {
        ByteReader.file(descriptor: fileHandle.fileDescriptor)
            .flatMap { reader in type(of: reader, matching: groups) }
    }

    /// Returns the type of a file that a reader gives.
    static func type(
        of reader: ByteReader,
        matching groups: [FileTypeMIMEGroup]?
    ) -> Result<FileType?, ByteReaderError> {
        let file = ByteSection(reader)
        return groups.map { GroupCandidate.candidates(for: $0).type(of: file) }
            ?? FileTypeDefinition.all.type(of: file)
    }
}
