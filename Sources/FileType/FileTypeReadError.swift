import Bytes
import Foundation

/// An error that tells you why the system cannot read a file.
///
/// You get this error from ``FileType/read(from:matching:)-(URL,_)``. For example, the file does not
/// exist, or your app does not have the permission to read it. To find out in code what happened,
/// use ``code``:
///
/// ```swift
/// switch FileType.read(from: url) {
///     case .success(let fileType): print(fileType?.mime ?? "unknown")
///     case .failure(let error) where error.code == .ENOENT: print("There is no such file")
///     case .failure(let error): print(error.localizedDescription)
/// }
/// ```
///
/// Damage in a file is not an error. If the library cannot recognize the content, the type is `nil`.
public struct FileTypeReadError: Error, Sendable, Hashable {
    /// The reason in words, such as `permission denied`.
    ///
    /// This text is for people, and it can change.
    public let reason: String
    /// The error code of the system, or `nil` if the reason does not come from the system.
    ///
    /// For example, a folder has no error code, because the system can open it.
    public let code: POSIXErrorCode?

    init(reason: String, code: POSIXErrorCode? = nil) {
        self.reason = reason
        self.code = code
    }

    init(_ error: ByteReaderError) {
        switch error {
            case .unreadable(let reason, let code): self.init(reason: reason, code: code)
            // The checks change these errors to an unknown type, so they do not get here
            case .damaged, .readLimitExceeded: self.init(reason: error.description)
        }
    }
}

extension FileTypeReadError: CustomStringConvertible, LocalizedError {
    /// A description that you can put after the path of the file, such as
    /// `it could not be read: permission denied`.
    ///
    /// For a full sentence, use `localizedDescription`.
    public var description: String { "it could not be read: \(reason)" }

    /// The reason in a full sentence, such as `The file could not be read: permission denied.`
    ///
    /// Foundation uses this text for `localizedDescription`.
    public var errorDescription: String? { "The file could not be read: \(reason)." }
}
