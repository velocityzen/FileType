import Foundation

// The functions of version 2 that read files. Each one calls `read(from:matching:)` and throws the
// error that it returns.
extension FileType {
    /// Reads a file and returns its type.
    ///
    /// - Parameter url: The URL of a file on this device.
    /// - Returns: The type, or `nil` if the library does not know it.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:), which returns a Result")
    public static func detect(contentsOf url: URL) throws -> FileType? {
        try read(from: url).get()
    }

    /// Reads a file and returns its type, if the type is in a MIME group.
    ///
    /// - Parameters:
    ///   - url: The URL of a file on this device.
    ///   - group: The MIME group to look for.
    /// - Returns: The type, or `nil` if the library finds no type in the group.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        contentsOf url: URL,
        matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try read(from: url, matching: [group]).get()
    }

    /// Reads a file and returns its type, if the type is in one of several MIME groups.
    ///
    /// - Parameters:
    ///   - url: The URL of a file on this device.
    ///   - groups: The MIME groups to look for.
    /// - Returns: The type, or `nil` if the library finds no type in the groups.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        contentsOf url: URL,
        matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try read(from: url, matching: groups).get()
    }

    /// Reads an open file and returns its type.
    ///
    /// - Parameter fileHandle: A handle to a file that is open for reading.
    /// - Returns: The type, or `nil` if the library does not know it.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:), which returns a Result")
    public static func detect(using fileHandle: FileHandle) throws -> FileType? {
        try read(from: fileHandle).get()
    }

    /// Reads an open file and returns its type, if the type is in a MIME group.
    ///
    /// - Parameters:
    ///   - fileHandle: A handle to a file that is open for reading.
    ///   - group: The MIME group to look for.
    /// - Returns: The type, or `nil` if the library finds no type in the group.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        using fileHandle: FileHandle,
        matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try read(from: fileHandle, matching: [group]).get()
    }

    /// Reads an open file and returns its type, if the type is in one of several MIME groups.
    ///
    /// - Parameters:
    ///   - fileHandle: A handle to a file that is open for reading.
    ///   - groups: The MIME groups to look for.
    /// - Returns: The type, or `nil` if the library finds no type in the groups.
    /// - Throws: A ``FileTypeReadError`` if the system cannot read the file.
    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        using fileHandle: FileHandle,
        matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try read(from: fileHandle, matching: groups).get()
    }
}
