import Foundation

/// The part of a file that a detection needs.
public enum FileTypeDataRequirement: Sendable, Hashable {
    /// The first bytes of the file are enough. The value is their number.
    case prefix(Int)
    /// The bytes that decide can be anywhere in the file.
    case fullFile
}

extension FileTypeDataRequirement {
    /// Returns the requirement that includes both.
    func union(_ other: FileTypeDataRequirement) -> FileTypeDataRequirement {
        switch (self, other) {
            case (.prefix(let count), .prefix(let otherCount)): .prefix(max(count, otherCount))
            case (.fullFile, _), (_, .fullFile): .fullFile
        }
    }
}

extension FileType {
    /// Returns the number of bytes at the start of a file that can exclude a type.
    ///
    /// If ``dataRequirement(for:)-(FileTypeExtension)`` is a prefix, this is the same number.
    public static func minimumPrefixBytes(for type: FileTypeExtension) -> Int {
        minimumPrefixBytes(for: [type])
    }

    /// Returns the number of bytes at the start of a file that can exclude all the types.
    public static func minimumPrefixBytes(for types: [FileTypeExtension]) -> Int {
        types.flatMap(FileTypeDefinition.definitions(for:)).minimumPrefix
    }

    /// Returns the number of bytes at the start of a file that can exclude a MIME group.
    public static func minimumPrefixBytes(for group: FileTypeMIMEGroup) -> Int {
        minimumPrefixBytes(for: [group])
    }

    /// Returns the number of bytes at the start of a file that can exclude all the MIME groups.
    public static func minimumPrefixBytes(for groups: [FileTypeMIMEGroup]) -> Int {
        FileTypeDefinition.definitions(for: groups).minimumPrefix
    }

    /// Returns the part of a file that the detection of a type needs.
    ///
    /// Audio files can have an ID3 header in front. Its size comes on top of a prefix.
    public static func dataRequirement(for type: FileTypeExtension) -> FileTypeDataRequirement {
        dataRequirement(for: [type])
    }

    /// Returns the part of a file that the detection of all the types needs.
    public static func dataRequirement(for types: [FileTypeExtension]) -> FileTypeDataRequirement {
        types.flatMap(FileTypeDefinition.definitions(for:)).requirement
    }

    /// Returns the part of a file that the detection of a MIME group needs.
    public static func dataRequirement(for group: FileTypeMIMEGroup) -> FileTypeDataRequirement {
        dataRequirement(for: [group])
    }

    /// Returns the part of a file that the detection of all the MIME groups needs.
    public static func dataRequirement(for groups: [FileTypeMIMEGroup]) -> FileTypeDataRequirement {
        FileTypeDefinition.definitions(for: groups).requirement
    }
}

extension [FileTypeDefinition] {
    fileprivate var minimumPrefix: Int {
        map(\.minimumPrefix).max() ?? 0
    }

    fileprivate var requirement: FileTypeDataRequirement {
        map(\.requirement).reduce(.prefix(0)) { $0.union($1) }
    }
}
