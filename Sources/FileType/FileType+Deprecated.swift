import Foundation

// These functions throw the error that `read(from:matching:)` returns.
extension FileType {
    @available(*, deprecated, message: "Use read(from:), which returns a Result")
    public static func detect(contentsOf url: URL) throws -> FileType? {
        try read(from: url).get()
    }

    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        contentsOf url: URL,
        matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try read(from: url, matching: [group]).get()
    }

    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        contentsOf url: URL,
        matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try read(from: url, matching: groups).get()
    }

    @available(*, deprecated, message: "Use read(from:), which returns a Result")
    public static func detect(using fileHandle: FileHandle) throws -> FileType? {
        try read(from: fileHandle).get()
    }

    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        using fileHandle: FileHandle,
        matching group: FileTypeMIMEGroup
    ) throws -> FileType? {
        try read(from: fileHandle, matching: [group]).get()
    }

    @available(*, deprecated, message: "Use read(from:matching:), which returns a Result")
    public static func detect(
        using fileHandle: FileHandle,
        matching groups: [FileTypeMIMEGroup]
    ) throws -> FileType? {
        try read(from: fileHandle, matching: groups).get()
    }
}
