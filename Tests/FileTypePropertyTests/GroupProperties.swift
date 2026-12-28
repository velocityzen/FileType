// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import Testing

    @testable import FileType

    @Suite("MIME group properties", .hegel)
    struct GroupProperties {
        /// A search in some groups gives the type of the file if it is in one of them, and none if it
        /// is in another group. Safety. Differential: the search in all groups.
        @Test(.hegel(testCases: 2_000))
        func groupsKeepTheType() throws {
            try property(reaching: [
                "in the only group", "in one of several groups", "in another group", "unknown",
            ]) { tc in
                let data = try SampleBytes.draw(tc)
                let groups = try tc.draw(
                    .array(of: .element(of: FileTypeMIMEGroup.allCases), count: 0...4),
                    named: "groups"
                )

                let type = FileType.detect(in: data)
                let inGroups = FileType.detect(in: data, matching: groups)
                if let type, groups.contains(type.mimeGroup) {
                    #expect(inGroups == type)
                    try tc.event(
                        groups.count == 1 ? "in the only group" : "in one of several groups"
                    )
                } else {
                    #expect(inGroups == nil)
                    try tc.event(type == nil ? "unknown" : "in another group")
                }
            }
        }
    }

#endif
