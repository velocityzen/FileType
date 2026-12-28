import Bytes
import Foundation

extension FileType {
    /// Returns the type of a file from its bytes.
    ///
    /// ```swift
    /// let fileType = FileType.detect(in: data)
    /// fileType?.type == .jpg  // true
    /// ```
    ///
    /// Pass all bytes of the file. The start of a file is often enough, but not for every type. For
    /// example, the start of a Word document looks like any other ZIP archive. To find out how many
    /// bytes a type needs, call ``dataRequirement(for:)-(FileTypeExtension)``.
    ///
    /// For a file on disk, ``read(from:matching:)-(URL,_)`` takes less memory, because it does not
    /// load the whole file.
    ///
    /// - Parameter data: The bytes of the file.
    /// - Returns: The type, or `nil` if the library does not know it.
    public static func detect(in data: Data) -> FileType? {
        detect(in: data, using: FileTypeDefinition.all)
    }

    /// Returns the type of a file from its bytes, if the type is in a MIME group.
    ///
    /// The search is faster than a search for all types, because it skips the other groups:
    ///
    /// ```swift
    /// guard let image = FileType.detect(in: data, matching: .image) else {
    ///     return  // The file is not an image
    /// }
    /// ```
    ///
    /// - Parameters:
    ///   - data: The bytes of the file.
    ///   - group: The MIME group to look for.
    /// - Returns: The type, or `nil` if the library finds no type in the group.
    public static func detect(in data: Data, matching group: FileTypeMIMEGroup) -> FileType? {
        detect(in: data, matching: [group])
    }

    /// Returns the type of a file from its bytes, if the type is in one of several MIME groups.
    ///
    /// The search is faster than a search for all types, because it skips the other groups:
    ///
    /// ```swift
    /// let media = FileType.detect(in: data, matching: [.audio, .video])
    /// ```
    ///
    /// - Parameters:
    ///   - data: The bytes of the file.
    ///   - groups: The MIME groups to look for. If the array is empty, the result is `nil`.
    /// - Returns: The type, or `nil` if the library finds no type in the groups.
    public static func detect(in data: Data, matching groups: [FileTypeMIMEGroup]) -> FileType? {
        detect(in: data, using: FileTypeDefinition.definitions(for: groups))
    }

    private static func detect(
        in data: Data,
        using definitions: [FileTypeDefinition]
    ) -> FileType? {
        switch definitions.type(of: ByteSection(ByteReader(data))) {
            case .success(let type): type
            // Bytes in memory are always readable
            case .failure: nil
        }
    }
}
