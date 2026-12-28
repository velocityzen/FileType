/// A group of file types that have the same first part in their MIME type.
///
/// For example, `image/jpeg` and `image/png` are both in the group ``image``. The raw value is the
/// first part of the MIME type, such as `image`.
///
/// Pass a group to ``FileType/detect(in:matching:)-(_,FileTypeMIMEGroup)`` to look only for types
/// of that group.
///
/// - Note: Only the MIME type decides the group. For example, the MIME type of a DICOM image is
///   `application/dicom`, so it is in the group ``application``.
///
/// A later version can add cases. If you use a `switch` over this enumeration, add an
/// `@unknown default` case, so that your code still compiles then.
@nonexhaustive
public enum FileTypeMIMEGroup: String, CaseIterable, Sendable {
    /// Documents, archives, programs and other files that have no group of their own.
    case application
    /// Music, speech and other sounds.
    case audio
    /// Fonts.
    case font
    /// Images, also with animation.
    case image
    /// 3D models.
    case model
    /// Text files for a special purpose, such as calendars and subtitles.
    case text
    /// Movies and other video.
    case video

    /// Creates a group from a MIME type, or returns `nil` if no group has its first part.
    init?(mime: String) {
        guard let separatorIndex = mime.firstIndex(of: "/") else {
            return nil
        }

        let majorType = String(mime[..<separatorIndex])
        self.init(rawValue: majorType)
    }
}

extension FileType {
    /// The group that the MIME type belongs to.
    ///
    /// For example, the group of `image/jpeg` is ``FileTypeMIMEGroup/image``.
    public var mimeGroup: FileTypeMIMEGroup {
        guard let mimeGroup = FileTypeMIMEGroup(mime: mime) else {
            preconditionFailure("Unsupported MIME type: \(mime)")
        }

        return mimeGroup
    }
}
