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
    /// This function does not know whether the data is a whole file. If the data ends inside an ID3
    /// header, the result is `nil`, because the audio after the header can have any format.
    ///
    /// - Parameter data: The bytes of the file.
    /// - Returns: The type, or `nil` if the library does not know it.
    public static func detect(in data: Data) -> FileType? {
        type(ofBytesIn: data, matching: nil)
    }

    /// Returns the type of a file from its bytes, if the type is in a MIME group.
    ///
    /// If the type of the file is in another group, the result is `nil`. For such a file, the search
    /// is usually faster than a search for all types:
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
    /// If the type of the file is in another group, the result is `nil`. For such a file, the search
    /// is usually faster than a search for all types:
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
        type(ofBytesIn: data, matching: groups)
    }

    private static func type(
        ofBytesIn data: Data,
        matching groups: [FileTypeMIMEGroup]?
    ) -> FileType? {
        // The data can be the first part of a file
        switch type(of: ByteReader(data), matching: groups, isComplete: false) {
            case .success(let type): type
            // Bytes in memory are always readable
            case .failure: nil
        }
    }
}
