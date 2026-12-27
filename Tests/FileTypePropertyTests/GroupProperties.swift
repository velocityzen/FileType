// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

import Foundation
import HegelTesting
import Testing

@testable import FileType

@Suite("MIME group properties", .hegel)
struct GroupProperties {
    /// Bytes that start with the signature of a rule, or any bytes.
    static let bytes: Gen<[UInt8]> = Gen { tc in
        let signatures = FileTypeMatch.all.flatMap { rule in
            (rule.matchBytes ?? []) + (rule.matchString ?? []).map { Array($0.utf8) }
        }
        let start = try tc.draw(.oneOf(.element(of: signatures), .bytes(count: 0...8)))
        return start + (try tc.draw(.bytes(count: 0...40)))
    }

    /// A search in one group gives a type of that group or none. If the type of a file is in the
    /// group, the search gives the same type.
    /// Safety. Differential: the search in all groups.
    @Test(.hegel(testCases: 2_000))
    func groupsKeepTheType() throws {
        try property(reaching: ["in the group", "in another group", "unknown"]) { tc in
            let data = Data(try tc.draw(Self.bytes, named: "bytes"))
            let group = try tc.draw(.element(of: FileTypeMIMEGroup.allCases), named: "group")

            let type = FileType.detect(in: data)
            let inGroup = FileType.detect(in: data, matching: group)
            #expect(inGroup == nil || inGroup?.mimeGroup == group)
            if type?.mimeGroup == group {
                #expect(inGroup == type)
                try tc.event("in the group")
            } else {
                try tc.event(type == nil ? "unknown" : "in another group")
            }
        }
    }
}

#endif
