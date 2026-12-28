// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import SampleFiles
    import Testing

    @testable import FileType

    @Suite("Matroska properties", .hegel)
    struct MatroskaProperties {
        private static let other = Gen<MatroskaElement>.oneOf(
            .element(of: [.cluster]),
            Gen<Int>.int(in: 0...300).map { .void(count: $0) }
        )

        /// The type depends only on the kinds of the tracks, and not on their order or on the
        /// elements around the list. A search in a group finds the same type.
        /// Safety. Model: the set of the tracks.
        @Test(.hegel(testCases: 2_000))
        func theTracksDecideTheType() throws {
            try property(reaching: ["mka", "mkv", "webm"]) { tc in
                let tracks = try tc.draw(
                    .array(of: .element(of: MatroskaElement.Track.allCases), count: 0...6),
                    named: "tracks"
                )
                let before = try tc.draw(.array(of: Self.other, count: 0...5), named: "before")
                let after = try tc.draw(.array(of: Self.other, count: 0...5), named: "after")
                let documentType = try tc.draw(
                    .element(of: ["matroska", "matroska", "webm"]),
                    named: "document type"
                )
                let isAudio = tracks.contains(.audio) && !tracks.contains(.video)
                let expected: FileTypeExtension =
                    documentType == "webm" ? .webm : isAudio ? .mka : .mkv
                let file = MatroskaElement.file(
                    before + [.tracks(tracks)] + after,
                    documentType: documentType
                )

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
