import Bytes
import FPBracket
import Foundation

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
    /// If the file ends inside its ID3 header, the type is MP3. The other audio formats also permit
    /// such a header, but few files have one.
    ///
    /// The function returns when it has the result. If the file is on a slow disk or on a network
    /// volume, do not call the function on the main thread.
    ///
    /// - Parameters:
    ///   - url: The URL of a file on this device. The function follows symbolic links.
    ///   - groups: The MIME groups to look for, or `nil` to look for all types. If the array is
    ///     empty, the type is always `nil`.
    /// - Returns: The type, or `nil` if the library does not know it. If the file does not exist or
    ///   the system cannot read it, the result is a failure with the reason.
    public static func read(
        from url: URL,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, FileTypeReadError> {
        // The path of a web address can also be the path of a file on this device
        guard url.isFileURL else {
            return .failure(FileTypeReadError(reason: "it is not the URL of a file"))
        }
        let withFile = ByteReader.file(at: url.path(percentEncoded: false))
        return withFile { reader in type(of: reader, matching: groups, isComplete: true) }
            .mapError(FileTypeReadError.init)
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
    /// - Returns: The type, or `nil` if the library does not know it. If the handle is closed or does
    ///   not belong to a file, or the system cannot read the file, the result is a failure with the
    ///   reason. For example, a pipe is not a file.
    public static func read(
        from fileHandle: FileHandle,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, FileTypeReadError> {
        descriptor(of: fileHandle)
            .flatMap { ByteReader.file(descriptor: $0) }
            .flatMap { reader in type(of: reader, matching: groups, isComplete: true) }
            .mapError(FileTypeReadError.init)
    }

    /// Reads the bytes of a reader and returns their type.
    ///
    /// Use this function if your code reads the file with the
    /// [Bytes](https://github.com/velocityzen/Bytes) package. The type and your own parser can then
    /// share one reader, so the start of the file is loaded only once:
    ///
    /// ```swift
    /// let withFile = ByteReader.file(at: "/path/to/photo.png")
    /// let size = withFile { reader in
    ///     FileType.read(from: reader).flatMap { fileType in
    ///         fileType?.type == .png ? pngSize(in: reader.limited(to: 1_000_000)) : .success(nil)
    ///     }
    /// }
    /// ```
    ///
    /// In this example, `pngSize(in:)` is your own parser.
    ///
    /// Like ``read(from:matching:)-(URL,_)``, it reads only the parts that identify the type. The
    /// reader must have all bytes of the file. For the first part of a file, use ``detect(in:)``.
    ///
    /// The reads count against the limit of the reader. `ByteReader.defaultLimit` is enough for all
    /// types. With a lower limit, the type can be `nil` or too general. For example, a DOCX file can
    /// have the type ZIP. In the example above, `limited(to:)` gives the parser a limit of its own,
    /// and it keeps the bytes that are already loaded.
    ///
    /// - Parameters:
    ///   - reader: A reader of a whole file.
    ///   - groups: The MIME groups to look for, or `nil` to look for all types. If the array is
    ///     empty, the type is always `nil`.
    /// - Returns: The type, or `nil` if the library does not know it. If the reader cannot get the
    ///   bytes, or its limit is too low to start the search, the result is the failure of the reader.
    public static func read(
        from reader: ByteReader,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> Result<FileType?, ByteReaderError> {
        type(of: reader, matching: groups, isComplete: true)
    }

    /// Returns the descriptor of a file handle, or a failure if the handle is closed.
    ///
    /// If a handle is closed, its property `fileDescriptor` stops the process. A read throws an
    /// error instead, so this function first reads zero bytes. This does not change the offset, and
    /// it does not wait for data in a pipe.
    private static func descriptor(of fileHandle: FileHandle) -> Result<Int32, ByteReaderError> {
        Result { try fileHandle.read(upToCount: 0) }
            .map { _ in fileHandle.fileDescriptor }
            // For a closed handle, Foundation gives the code of an earlier error of the system
            .mapError { _ in .unreadable("the file handle is not open", code: .EBADF) }
    }

    /// Returns the type of a file that a reader gives.
    ///
    /// - Parameters:
    ///   - reader: The reader for the bytes.
    ///   - groups: The MIME groups to look for, or `nil` to look for all types.
    ///   - isComplete: A Boolean value that indicates whether the reader has all bytes of the file.
    static func type(
        of reader: ByteReader,
        matching groups: [FileTypeMIMEGroup]?,
        isComplete: Bool
    ) -> Result<FileType?, ByteReaderError> {
        let file = ByteSection(reader)
        return groups.map {
            GroupSearch(groups: MIMEGroupSet($0)).type(of: file, isComplete: isComplete)
        } ?? FileTypeDefinition.all.type(of: file, isComplete: isComplete)
    }
}
