// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import Testing

    @testable import FileType

    @Suite("MIME group properties", .hegel)
    struct GroupProperties {
        /// A search in one group gives a type of that group or none. If the type of a file is in
        /// the group, the search gives the same type. Safety. Differential: the search in all
        /// groups.
        @Test(.hegel(testCases: 2_000))
        func groupsKeepTheType() throws {
            try property(reaching: ["in the group", "in another group", "unknown"]) { tc in
                let data = try SampleBytes.draw(tc)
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
