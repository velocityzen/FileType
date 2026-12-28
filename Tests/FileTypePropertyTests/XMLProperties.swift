// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Foundation
    import HegelTesting
    import Testing

    @testable import FileType

    @Suite("XML properties", .hegel)
    struct XMLProperties {
        /// Text that can hide the end of a part, or look like the first element.
        private static func text(without excluded: Character? = nil) -> Gen<String> {
            let pieces = ["<", ">", "'", "\"", "[", "]", "<svg>", "<!x>", "a", " ", "é", "\r\n"]
            return Gen<[String]>
                .array(
                    of: .element(of: pieces.filter { $0.first != excluded }),
                    count: 0...6
                )
                .map { $0.joined() }
        }

        private static let comment = text().map { "<!--\($0)-->" }
        private static let instruction = text().map { "<?a \($0)?>" }
        private static let entity = Gen<String>.oneOf(
            text(without: "'").map { "<!ENTITY a '\($0)'>" },
            text(without: "\"").map { "<!ENTITY a \"\($0)\">" }
        )
        private static let declaration = Gen<[String]>
            .array(of: .oneOf(comment, instruction, entity, .element(of: [" "])), count: 0...4)
            .map { "<!DOCTYPE a [\($0.joined())]>" }

        /// The name of the first element decides the type, and nothing before it changes that.
        /// Safety. Model: the name of the element.
        @Test(.hegel(testCases: 2_000))
        func theFirstElementDecidesTheType() throws {
            let types: [String: FileTypeExtension] = [
                "svg": .svg, "MPD": .mpd, "SmoothStreamingMedia": .ism,
            ]
            try property(reaching: ["svg", "mpd", "ism", "other"]) { tc in
                let prolog = try tc.draw(
                    .array(
                        of: .oneOf(
                            Self.comment,
                            Self.instruction,
                            Self.declaration,
                            .element(of: [" ", "\r\n"])
                        ),
                        count: 0...5
                    ),
                    named: "prolog"
                )
                let name = try tc.draw(
                    .element(of: types.keys.sorted() + ["html"]),
                    named: "name"
                )
                let prefix = try tc.draw(.element(of: ["", "x:"]), named: "prefix")
                let rest = try tc.draw(Self.text(), named: "rest")
                let text = "\(prolog.joined())<\(prefix)\(name) \(rest)"

                let expected = types[name]
                #expect(FileType.detect(in: Data(text.utf8))?.type == expected)
                try tc.event(expected?.canonicalFileExtension ?? "other")
            }
        }
    }

#endif
