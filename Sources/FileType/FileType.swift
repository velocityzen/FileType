import Foundation

/// The type of a file: its extension and its MIME type.
public struct FileType: Hashable, Sendable {
    public let type: FileTypeExtension
    public let ext: String
    public let mime: String
}

extension FileType {
    /// Returns the types of the files with an extension.
    ///
    /// Some extensions have more than one type. For example, HEIC images and HEIC sequences have
    /// different MIME types.
    public static func all(for type: FileTypeExtension) -> [FileType] {
        typesByExtension[type] ?? []
    }

    /// Returns the types whose MIME type is in a group.
    public static func all(for group: FileTypeMIMEGroup) -> [FileType] {
        typesByMIMEGroup[group] ?? []
    }

    /// Returns the type with an extension. If there are several, this is the most general one.
    static func mostGeneralType(withExtension ext: String) -> FileType? {
        // The definition for a general type comes after the definitions for the more exact ones
        FileTypeDefinition.all.reversed().lazy.flatMap(\.types).first { $0.ext == ext }
    }

    /// All types that the definitions can find, in the order of their extensions.
    static let all: [FileType] = Set(FileTypeDefinition.all.flatMap(\.types)).sorted(by: isBefore)

    private static let typesByExtension = Dictionary(grouping: all, by: \.type)
    private static let typesByMIMEGroup = Dictionary(grouping: all, by: \.mimeGroup)

    /// Orders types by their extension, and then by their MIME type.
    private static func isBefore(_ left: FileType, _ right: FileType) -> Bool {
        left.ext == right.ext
            ? left.mime.localizedStandardCompare(right.mime) == .orderedAscending
            : left.ext < right.ext
    }
}
