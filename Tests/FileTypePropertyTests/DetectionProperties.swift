// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Bytes
    import Foundation
    import HegelTesting
    import SampleFiles
    import Testing

    @testable import FileType

    @Suite("Detection properties", .hegel)
    struct DetectionProperties {
        /// The same bytes give the same type from `Data`, from a slice, from a URL and from a file
        /// handle at any offset.
        /// Safety. Differential: the search in `Data`.
        @Test(.hegel(testCases: 1_000))
        func eachSourceGivesTheSameType() throws {
            try property(reaching: ["known", "unknown"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                let before = try tc.draw(.int(in: 0...20), named: "bytes before the slice")
                let offset = try tc.draw(.int(in: 0...100_000), named: "offset of the handle")

                let type = FileType.detect(in: bytes)
                let slice = (Data(repeating: 0xFF, count: before) + bytes).dropFirst(before)
                #expect(FileType.detect(in: slice) == type)
                try withTemporaryFile(bytes) { url in
                    #expect(FileType.read(from: url) == .success(type))
                    let fileHandle = try FileHandle(forReadingFrom: url)
                    defer { try? fileHandle.close() }
                    try fileHandle.seek(toOffset: UInt64(offset))
                    #expect(FileType.read(from: fileHandle) == .success(type))
                    #expect(try fileHandle.offset() == UInt64(offset))
                }
                try tc.event(type == nil ? "unknown" : "known")
            }
        }

        /// A damaged file gives a type or none. It never crashes, and the cost of its reads grows
        /// with its size and not with the numbers in it. Safety. Bound: a limit on the cost does
        /// not change the answer.
        @Test(.hegel(testCases: 5_000))
        func damageHasALimitedCost() throws {
            try property(reaching: ["checked", "signature only", "unknown"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                // The shortest part that a check reads one by one is a PNG chunk of 12 bytes. The
                // other parts are read at most four times.
                let limit = ByteReader.minimumCost * (bytes.count / 12 + 200) + 4 * bytes.count

                let type = FileTypeDefinition.all.type(
                    of: ByteSection(ByteReader(bytes, limit: .max))
                )
                let limited = FileTypeDefinition.all.type(
                    of: ByteSection(ByteReader(bytes, limit: limit))
                )
                #expect(throws: Never.self) { try type.get() }
                #expect(limited == type)

                let isChecked = FileTypeDefinition.all.contains {
                    $0.requirement == .fullFile && $0.signature.matches(bytes.bytes)
                }
                try tc.event(
                    isChecked ? "checked" : try type.get() == nil ? "unknown" : "signature only"
                )
            }
        }

        /// ID3 headers of any size before a file do not change its type, with or without a footer.
        /// The headers alone say nothing about the type.
        /// Safety. Metamorphic: the file without the header.
        @Test(.hegel(testCases: 2_000))
        func anID3HeaderKeepsTheType() throws {
            try property(reaching: ["audio", "other", "unknown"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                let count = try tc.draw(.int(in: 1...3), named: "headers")
                let hasFooter = try tc.draw(.bool(), named: "footer")
                let size = try tc.draw(
                    .oneOf(.element(of: [0, 1, 127, 128, 16_383, 16_384]), .int(in: 0...40_000)),
                    named: "size"
                )
                let fill = try tc.draw(.bytes(count: 1...16), named: "content")
                let version =
                    [UInt8(try tc.draw(.int(in: 1...0x1F), named: "version"))]
                    + (try tc.draw(.bytes(count: 2...2), named: "revision and flags"))
                // A signature far from the start of a file can be inside the header
                let inside = try tc.draw(
                    .optional(.element(of: FileTypeDefinition.all)),
                    named: "definition inside"
                )
                let signature = try inside?.signature.draw(tc).dropFirst(10) ?? []

                let content = (signature + (0..<size).map { fill[$0 % fill.count] }).prefix(size)
                let sizeBytes = [21, 14, 7, 0].map { UInt8(size >> $0 & 0x7F) }
                let header = Data("ID3".utf8) + version + sizeBytes + content
                let footer = hasFooter ? Data("3DI".utf8) + version + sizeBytes : Data()
                let headers = Data((0..<count).map { _ in header + footer }.joined())

                let type = FileType.detect(in: bytes)
                #expect(FileType.detect(in: headers + bytes) == type)
                try tc.event(
                    type == nil ? "unknown" : type?.mimeGroup == .audio ? "audio" : "other"
                )
            }
        }

        /// The bytes that a signature describes have it. If no check is necessary, the type is that
        /// of the definition, or of an earlier definition.
        /// Safety. Model: the definitions one by one.
        @Test(.hegel(testCases: 3_000))
        func signaturesGiveTheirType() throws {
            try property(reaching: ["this definition", "an earlier definition"]) { tc in
                let definitions = FileTypeDefinition.all
                let index = try tc.draw(.int(in: 0...definitions.count - 1), named: "definition")
                let definition = definitions[index]
                // The other bytes often have the signature of another definition, so that the order
                // counts
                let other = try tc.draw(
                    .optional(.element(of: definitions)),
                    named: "other definition"
                )
                let under = try other?.signature.draw(tc) ?? []
                let mixed = try definition.signature.draw(tc, over: under)
                let rest = try tc.draw(.bytes(count: 0...40), named: "rest")
                // A few signatures limit the size of the file
                let bytes =
                    try [mixed + rest, mixed].first { definition.signature.matches($0.span.bytes) }
                    ?? definition.signature.draw(tc)
                let hasSignature = definition.signature.matches(bytes.span.bytes)
                #expect(hasSignature)

                let section = ByteSection(ByteReader(Data(bytes)))
                let type = try definitions.type(of: section).get()
                // A tar header has a checksum, but its definition reads no more than the signature
                // needs
                if definition.requirement == .prefix(definition.signature.length),
                    definition.types.first?.type != .tar
                {
                    #expect(try [definition].type(of: section).get() == definition.types.first)
                    let earlier = definitions[...index].flatMap(\.types)
                    #expect(type.map(earlier.contains) == true)
                    try tc.event(
                        type == definition.types.first ? "this definition" : "an earlier definition"
                    )
                }
            }
        }
    }

#endif
