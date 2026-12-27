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

    private static let typesByExtension = sortedTypes(by: \.type)
    private static let typesByMIMEGroup = sortedTypes(by: \.mimeGroup)

    private static func sortedTypes<Key: Hashable>(by key: (FileType) -> Key) -> [Key: [FileType]] {
        Dictionary(grouping: Format.allCases.map(\.fileType), by: key)
            .mapValues { types in types.sorted(by: isBefore) }
    }

    /// Orders types by their extension, and then by their MIME type.
    private static func isBefore(_ left: FileType, _ right: FileType) -> Bool {
        left.ext == right.ext
            ? left.mime.localizedStandardCompare(right.mime) == .orderedAscending
            : left.ext < right.ext
    }
}
