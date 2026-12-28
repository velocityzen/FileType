import Foundation

/// The part of a file that the library needs to detect a type.
///
/// A requirement tells you how much of a file to download, or to read from a slow source. You get
/// it from ``FileType/dataRequirement(for:)-(FileTypeExtension)``.
public enum FileTypeDataRequirement: Sendable, Hashable {
    /// The first bytes of the file are enough. The associated value is the number of bytes.
    case prefix(Int)
    /// The bytes that identify the type can be anywhere in the file.
    ///
    /// If the file is on disk, call ``FileType/read(from:matching:)-(URL,_)``. That function finds
    /// the parts that it needs and does not load the whole file.
    case fullFile
}

extension FileTypeDataRequirement {
    /// Returns a requirement that is enough for both types.
    func union(_ other: FileTypeDataRequirement) -> FileTypeDataRequirement {
        switch (self, other) {
            case (.prefix(let count), .prefix(let otherCount)): .prefix(max(count, otherCount))
            case (.fullFile, _), (_, .fullFile): .fullFile
        }
    }
}

extension FileType {
    /// Returns the part of a file that is necessary to detect a type.
    ///
    /// Use this function if you download a file and want to know its type early:
    ///
    /// ```swift
    /// switch FileType.dataRequirement(for: .mkv) {
    ///     case .prefix(let count): print("Download \(count) bytes")
    ///     case .fullFile: print("Download the whole file")
    /// }
    /// ```
    ///
    /// Some types start with the same bytes as a more exact type. For example, a Word document is
    /// also a ZIP archive, so the first bytes cannot show that a file is only a ZIP archive. The
    /// result is then enough to tell these types apart.
    ///
    /// Some audio files start with an ID3 header, which contains tags and often a cover image. If a
    /// file has such a header, add the size of the header to the prefix.
    ///
    /// - Parameter type: The type that you want to detect.
    /// - Returns: The part of the file to pass to ``detect(in:)``.
    public static func dataRequirement(for type: FileTypeExtension) -> FileTypeDataRequirement {
        dataRequirement(for: [type])
    }

    /// Returns the part of a file that is necessary to detect any of several types.
    ///
    /// If one of the types needs the full file, the result is ``FileTypeDataRequirement/fullFile``.
    /// If not, the result is the longest prefix. For files with an ID3 header, see
    /// ``dataRequirement(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter types: The types that you want to detect.
    /// - Returns: The part of the file to pass to ``detect(in:)``.
    public static func dataRequirement(for types: [FileTypeExtension]) -> FileTypeDataRequirement {
        FileTypeDefinition.requirement { types.contains($0.type) }
    }

    /// Returns the part of a file that is necessary to detect any type in a MIME group.
    ///
    /// For files with an ID3 header, see ``dataRequirement(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter group: The MIME group that you want to detect.
    /// - Returns: The part of the file to pass to ``detect(in:matching:)-(_,FileTypeMIMEGroup)``.
    public static func dataRequirement(for group: FileTypeMIMEGroup) -> FileTypeDataRequirement {
        dataRequirement(for: [group])
    }

    /// Returns the part of a file that is necessary to detect any type in several MIME groups.
    ///
    /// For files with an ID3 header, see ``dataRequirement(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter groups: The MIME groups that you want to detect.
    /// - Returns: The part of the file to pass to
    ///   ``detect(in:matching:)-(_,[FileTypeMIMEGroup])``.
    public static func dataRequirement(for groups: [FileTypeMIMEGroup]) -> FileTypeDataRequirement {
        FileTypeDefinition.requirement { groups.contains($0.mimeGroup) }
    }

    /// Returns the number of bytes at the start of a file that can rule out a type.
    ///
    /// If these bytes do not match the type, the file has another type, and you can stop a download
    /// early. If they match, some types still need more of the file. For example, a Word document
    /// is a ZIP archive. The first 4 bytes show whether a file is a ZIP archive, but not whether it
    /// is a Word document.
    ///
    /// The number can be smaller than the prefix of ``dataRequirement(for:)-(FileTypeExtension)``,
    /// because that prefix must also exclude the more exact types.
    ///
    /// - Parameter type: The type that you want to rule out.
    /// - Returns: The number of bytes.
    public static func minimumPrefixBytes(for type: FileTypeExtension) -> Int {
        minimumPrefixBytes(for: [type])
    }

    /// Returns the number of bytes at the start of a file that can rule out several types.
    ///
    /// The result is the largest number that one of the types needs. See
    /// ``minimumPrefixBytes(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter types: The types that you want to rule out.
    /// - Returns: The number of bytes.
    public static func minimumPrefixBytes(for types: [FileTypeExtension]) -> Int {
        types.flatMap(FileTypeDefinition.definitions(for:)).minimumPrefixLength
    }

    /// Returns the number of bytes at the start of a file that can rule out a MIME group.
    ///
    /// The result is the largest number that a type in the group needs. See
    /// ``minimumPrefixBytes(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter group: The MIME group that you want to rule out.
    /// - Returns: The number of bytes.
    public static func minimumPrefixBytes(for group: FileTypeMIMEGroup) -> Int {
        minimumPrefixBytes(for: [group])
    }

    /// Returns the number of bytes at the start of a file that can rule out several MIME groups.
    ///
    /// The result is the largest number that a type in the groups needs. See
    /// ``minimumPrefixBytes(for:)-(FileTypeExtension)``.
    ///
    /// - Parameter groups: The MIME groups that you want to rule out.
    /// - Returns: The number of bytes.
    public static func minimumPrefixBytes(for groups: [FileTypeMIMEGroup]) -> Int {
        GroupCandidate.candidates(for: groups).map(\.definition).minimumPrefixLength
    }
}

extension [FileTypeDefinition] {
    /// The number of bytes at the start of a file that can rule out all definitions in the array.
    fileprivate var minimumPrefixLength: Int {
        map(\.minimumPrefixLength).max() ?? 0
    }
}

extension [FileTypeDataRequirement] {
    /// The part of a file that is enough for all requirements in the array.
    var union: FileTypeDataRequirement {
        reduce(.prefix(0)) { $0.union($1) }
    }
}
