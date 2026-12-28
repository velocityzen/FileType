// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import SampleFiles
    import Testing

    @testable import FileType

    @Suite("ASF properties", .hegel)
    struct ASFProperties {
        private static let object = Gen<ASFObject>.oneOf(
            .element(of: [.audioStream, .videoStream, .commandStream]),
            Gen<Int>.int(in: 0...100).map { .other(count: $0) }
        )

        /// The type depends only on the kinds of the streams, and not on their order, on the other
        /// objects or on a damaged object after them. A search in a group finds the same type.
        /// Safety. Model: the set of the objects.
        @Test(.hegel(testCases: 2_000))
        func theStreamsDecideTheType() throws {
            try property(reaching: ["wma", "wmv", "asf"]) { tc in
                let objects = try tc.draw(.array(of: Self.object, count: 0...8), named: "objects")
                let kinds = Set(objects)
                let expected: FileTypeExtension =
                    kinds.contains(.videoStream)
                    ? .wmv : kinds.contains(.audioStream) ? .wma : .asf
                // An object cannot be shorter than its own header
                let size = try tc.draw(.int(in: 0...23), named: "size of the damaged object")
                let file = ASFObject.file(objects, rest: ASFObject.header(size: UInt64(size)))

                let type = FileType.detect(in: file)
                #expect(type?.type == expected)
                for group in FileTypeMIMEGroup.allCases {
                    #expect(
                        FileType.detect(in: file, matching: group)
                            == type.flatMap { $0.mimeGroup == group ? $0 : nil }
                    )
                }
                try tc.event(expected.canonicalFileExtension)
            }
        }
    }

#endif
