import Bytes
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
        switch rules.type(of: ByteSection(ByteReader(data))) {
            case .success(let type): type
            // Bytes in memory are always readable
            case .failure: nil
        }
    }
}
