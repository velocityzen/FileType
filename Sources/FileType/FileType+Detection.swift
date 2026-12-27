import BytesReader
import FPBracket
import Foundation

extension FileType {
    /// Finds the type of a file from its bytes.
    public static func detect(in data: Data) -> FileType? {
        detect(in: data, with: FormatRule.all)
    }

    /// Finds the type of a file from its bytes, if it is in a MIME group.
    public static func detect(in data: Data, matching group: FileTypeMIMEGroup) -> FileType? {
        detect(in: data, matching: [group])
    }

    /// Finds the type of a file from its bytes, if it is in one of the MIME groups.
    public static func detect(in data: Data, matching groups: [FileTypeMIMEGroup]) -> FileType? {
        detect(in: data, with: FormatRule.rules(for: groups))
    }

    /// Finds the type of the file at a URL.
    public static func detect(contentsOf url: URL) throws -> FileType? {
        try detect(contentsOf: url, with: FormatRule.all).get()
    }

    /// Finds the type of the file at a URL, if it is in a MIME group.
    public static func detect(
        contentsOf url: URL, matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try detect(contentsOf: url, matching: [group])
    }

    /// Finds the type of the file at a URL, if it is in one of the MIME groups.
    public static func detect(
        contentsOf url: URL, matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try detect(contentsOf: url, with: FormatRule.rules(for: groups)).get()
    }

    /// Finds the type of an open file.
    public static func detect(using fileHandle: FileHandle) throws -> FileType? {
        try detect(using: fileHandle, with: FormatRule.all).get()
    }

    /// Finds the type of an open file, if it is in a MIME group.
    public static func detect(
        using fileHandle: FileHandle, matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try detect(using: fileHandle, matching: [group])
    }

    /// Finds the type of an open file, if it is in one of the MIME groups.
    public static func detect(
        using fileHandle: FileHandle, matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try detect(using: fileHandle, with: FormatRule.rules(for: groups)).get()
    }
}

// Each source of bytes only makes a reader. The rules do not know where the bytes come from.
extension FileType {
    private static func detect(in data: Data, with rules: [FormatRule]) -> FileType? {
        switch type(of: ByteReader(data), with: rules) {
            case .success(let type): type
            // Bytes in memory are always readable
            case .failure: nil
        }
    }

    private static func detect(
        contentsOf url: URL, with rules: [FormatRule]
    ) -> Result<FileType?, ReadError> {
        let file = ByteReader.file(at: url.path(percentEncoded: false))
        return file { reader in type(of: reader, with: rules) }
    }

    private static func detect(
        using fileHandle: FileHandle, with rules: [FormatRule]
    ) -> Result<FileType?, ReadError> {
        ByteReader.file(descriptor: fileHandle.fileDescriptor)
            .flatMap { reader in type(of: reader, with: rules) }
    }

    private static func type(
        of reader: ByteReader, with rules: [FormatRule]
    ) -> Result<FileType?, ReadError> {
        rules.format(of: ByteSection(reader)).map { $0?.fileType }
    }
}
