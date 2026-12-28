import Foundation

/// The type of a file: its usual file extension and its MIME type.
///
/// FileType looks at the content of a file, not at its name. To get the type of a file, call
/// ``read(from:matching:)-(URL,_)``. If the bytes are already in memory, call ``detect(in:)``:
///
/// ```swift
/// if let fileType = FileType.detect(in: data) {
///     print(fileType.ext)  // jpg
///     print(fileType.mime)  // image/jpeg
/// }
/// ```
public struct FileType: Hashable, Sendable {
    /// The type as an enumeration case, which you can compare or use in a `switch` statement.
    ///
    /// Two file types can have the same case and different MIME types. For example, a HEIC image
    /// and a sequence of HEIC images are both ``FileTypeExtension/heic``.
    public let type: FileTypeExtension
    /// The usual file extension, without a dot, such as `jpg`.
    public let ext: String
    /// The MIME type, such as `image/jpeg`.
    public let mime: String
}

extension FileType {
    /// Returns the file types for an enumeration case.
    ///
    /// Most cases have one file type. A few have several, which differ in their MIME types:
    ///
    /// ```swift
    /// FileType.all(for: .heic).map(\.mime)
    /// // ["image/heic", "image/heic-sequence", "image/heif", "image/heif-sequence"]
    /// ```
    ///
    /// - Parameter type: The case to look up.
    /// - Returns: The file types, in the alphabetical order of their MIME types.
    public static func all(for type: FileTypeExtension) -> [FileType] {
        typesByExtension[type] ?? []
    }

    /// Returns the file types in a MIME group.
    ///
    /// Use this function to list the formats that your app accepts, for example all images.
    ///
    /// - Parameter group: The MIME group to look up.
    /// - Returns: The file types, in the alphabetical order of their file extensions.
    public static func all(for group: FileTypeMIMEGroup) -> [FileType] {
        typesByMIMEGroup[group] ?? []
    }

    /// Returns the file type for a file extension, or `nil` if the library does not know it.
    ///
    /// If several file types have the extension, the result is the most general one. For example,
    /// `mpg` gives `video/mpeg`, and not `video/MP2P`.
    ///
    /// - Parameter ext: A file extension in the form of ``ext``, without a dot.
    static func mostGeneralType(withExtension ext: String) -> FileType? {
        // The definition of a general type comes after the definitions of the more exact ones
        FileTypeDefinition.all.reversed().lazy.flatMap(\.types).first { $0.ext == ext }
    }

    /// All file types that the library can detect, in alphabetical order.
    static let all: [FileType] = Set(FileTypeDefinition.all.flatMap(\.types))
        .sorted(by: areInIncreasingOrder)

    private static let typesByExtension = Dictionary(grouping: all, by: \.type)
    private static let typesByMIMEGroup = Dictionary(grouping: all, by: \.mimeGroup)

    /// Orders file types by their file extension, and then by their MIME type.
    private static func areInIncreasingOrder(_ lhs: FileType, _ rhs: FileType) -> Bool {
        lhs.ext == rhs.ext
            ? lhs.mime.localizedStandardCompare(rhs.mime) == .orderedAscending
            : lhs.ext < rhs.ext
    }
}
