import BytesReader
import Foundation

extension FileType {
    /// Finds the type of a file from its bytes.
    public static func detect(in data: Data) -> FileType? {
        detect(in: data, with: FormatRule.all)
    }

    /// Finds the type of a file from its bytes, if it is in a MIME group.
    public static func detect(in data: Data, matching group: FileTypeMIMEGroup) -> FileType? {
        detect(in: data, matching: [group])
    }

    /// Finds the type of a file from its bytes, if it is in one of the MIME groups.
    public static func detect(in data: Data, matching groups: [FileTypeMIMEGroup]) -> FileType? {
        detect(in: data, with: FormatRule.rules(for: groups))
    }

    private static func detect(in data: Data, with rules: [FormatRule]) -> FileType? {
        switch rules.format(of: ByteSection(ByteReader(data))) {
            case .success(let format): format?.fileType
            // Bytes in memory are always readable
            case .failure: nil
        }
    }
}
