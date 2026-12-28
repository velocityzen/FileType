// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import Testing

    @testable import FileType

    @Suite("MIME group properties", .hegel)
    struct GroupProperties {
        /// A search in one group gives the type of the file if it is in the group, and none if it is
        /// in another group. Safety. Differential: the search in all groups.
        @Test(.hegel(testCases: 2_000))
        func groupsKeepTheType() throws {
            try property(reaching: ["in the group", "in another group", "unknown"]) { tc in
                let data = try SampleBytes.draw(tc)
                let group = try tc.draw(.element(of: FileTypeMIMEGroup.allCases), named: "group")

                let type = FileType.detect(in: data)
                let inGroup = FileType.detect(in: data, matching: group)
                if type?.mimeGroup == group {
                    #expect(inGroup == type)
                    try tc.event("in the group")
                } else {
                    #expect(inGroup == nil)
                    try tc.event(type == nil ? "unknown" : "in another group")
                }
            }
        }
    }

#endif
