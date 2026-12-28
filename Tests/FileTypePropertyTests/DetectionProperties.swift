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
        /// handle at any offset, in a search for all types and in a search in some groups. Only a
        /// file that ends inside an ID3 header can have the type MP3 at a URL and none in `Data`.
        /// Safety. Differential: the search in `Data`.
        @Test(.hegel(testCases: 1_000))
        func eachSourceGivesTheSameType() throws {
            try property(reaching: ["known", "unknown"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                let before = try tc.draw(.int(in: 0...20), named: "bytes before the slice")
                let after = try tc.draw(.bytes(count: 0...600), named: "bytes after the slice")
                let offset = try tc.draw(.int(in: 0...100_000), named: "offset of the handle")
                let groups = try tc.draw(
                    .optional(.array(of: .element(of: FileTypeMIMEGroup.allCases), count: 0...4)),
                    named: "groups"
                )
                let detect = { (data: Data) in
                    groups.map { FileType.detect(in: data, matching: $0) }
                        ?? FileType.detect(in: data)
                }

                let type = detect(bytes)
                let longer = Data(repeating: 0xFF, count: before) + bytes + after
                #expect(detect(longer.dropFirst(before).prefix(bytes.count)) == type)
                let fileType = try FileType.read(from: ByteReader(bytes), matching: groups).get()
                if fileType != type {
                    #expect(bytes.starts(with: Data("ID3".utf8)))
                    #expect(fileType == FileTypeDefinition.mp3)
                }
                try withTemporaryFile(bytes) { url in
                    #expect(FileType.read(from: url, matching: groups) == .success(fileType))
                    let fileHandle = try FileHandle(forReadingFrom: url)
                    defer { try? fileHandle.close() }
                    try fileHandle.seek(toOffset: UInt64(offset))
                    #expect(FileType.read(from: fileHandle, matching: groups) == .success(fileType))
                }
                try tc.event(type == nil ? "unknown" : "known")
            }
        }

        /// A reader gives the same type if it loads any number of bytes at a time, and if it already
        /// read other parts of the file. After the search, each read still gives the same result.
        /// Safety. Differential: a new reader of bytes in memory.
        @Test(.hegel(testCases: 1_000))
        func aReaderInUseGivesTheSameType() throws {
            try property(reaching: ["known", "unknown", "read before"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                let windowSize = try tc.draw(
                    .oneOf(.element(of: [0, 1, 4_096, 1_000_000]), .int(in: 0...10_000)),
                    named: "window size"
                )
                let offset = Gen<Int>.oneOf(.int(in: 0...600), .int(in: 0...max(0, bytes.count)))
                let before = try tc.draw(.array(of: offset, count: 0...6), named: "reads before")
                let after = try tc.draw(.array(of: offset, count: 1...6), named: "reads after")

                let reader = ByteReader(size: bytes.count, windowSize: windowSize) { span, start in
                    for byte in bytes.dropFirst(start).prefix(span.freeCapacity) {
                        span.append(byte)
                    }
                    return .success(())
                }
                for start in before {
                    _ = reader.read(at: start, count: 16)
                }
                let type = FileType.read(from: reader)
                #expect(type == FileType.read(from: ByteReader(bytes)))
                for start in after {
                    let expected = ByteReader(bytes).read(at: start, count: 16)
                    #expect(reader.read(at: start, count: 16) == expected)
                }
                try tc.event(try type.get() == nil ? "unknown" : "known")
                if !before.isEmpty { try tc.event("read before") }
            }
        }

        /// A detection does not change the offset of a file handle. Safety. Invariant.
        @Test(.hegel(testCases: 500))
        func aFileHandleKeepsItsOffset() throws {
            try property { tc in
                let bytes = try SampleBytes.draw(tc)
                let offset = try tc.draw(.int(in: 0...100_000), named: "offset of the handle")
                try withTemporaryFile(bytes) { url in
                    let fileHandle = try FileHandle(forReadingFrom: url)
                    defer { try? fileHandle.close() }
                    try fileHandle.seek(toOffset: UInt64(offset))
                    _ = FileType.read(from: fileHandle)
                    #expect(try fileHandle.offset() == UInt64(offset))
                }
            }
        }

        /// The part of a file that the library states for its type gives this type.
        /// Safety. Differential: the search in the whole file.
        @Test(.hegel(testCases: 5_000))
        func theStatedPrefixIsEnough() throws {
            try property(reaching: ["prefix", "full file"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                // For a file with an ID3 header, the prefix is not enough
                guard let type = FileType.detect(in: bytes), !bytes.starts(with: Data("ID3".utf8))
                else {
                    return
                }
                switch FileType.dataRequirement(for: type.type) {
                    case .prefix(let count):
                        #expect(FileType.detect(in: bytes.prefix(count)) == type)
                        try tc.event("prefix")
                    case .fullFile: try tc.event("full file")
                }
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
                // The 200 short reads are for small files. The search reads the first 512 bytes again
                // after each of the 16 ID3 headers and footers that it can skip. That costs as much as
                // 136 short reads.
                let limit = ByteReader.minimumCost * (bytes.count / 12 + 200) + 4 * bytes.count
                let lastRead = max(bytes.count, ByteReader.minimumCost)
                let reader = ByteReader(bytes, limit: limit + lastRead)
                let isComplete = try tc.draw(.bool(), named: "is complete")

                let type = FileTypeDefinition.all.type(
                    of: ByteSection(ByteReader(bytes, limit: .max)),
                    isComplete: isComplete
                )
                let limited = FileTypeDefinition.all.type(
                    of: ByteSection(reader),
                    isComplete: isComplete
                )
                #expect(throws: Never.self) { try type.get() }
                #expect(limited == type)
                // The type can be the same although a read went over the limit. After such a read,
                // too little of the limit is left to read the whole file.
                let isWithinLimit = (try? reader.read(at: 0, count: bytes.count).get()) != nil
                #expect(isWithinLimit)

                let isChecked = FileTypeDefinition.all.contains {
                    $0.requirement == .fullFile && $0.signature.matches(bytes.bytes)
                }
                try tc.event(
                    isChecked ? "checked" : try type.get() == nil ? "unknown" : "signature only"
                )
            }
        }

        /// ID3 headers of any size before a file do not change its type, with or without a footer.
        /// Only MP3 audio that starts late has a type because of a header.
        /// Safety. Metamorphic: the file without the header.
        @Test(.hegel(testCases: 2_000))
        func anID3HeaderKeepsTheType() throws {
            try property(reaching: ["audio", "other", "unknown"]) { tc in
                let bytes = try SampleBytes.draw(tc)
                // After a header, a footer at the start of the file belongs to this header
                try tc.assume(!bytes.starts(with: Data("3DI".utf8)))
                // The library skips 16 headers and footers, and the file can have its own headers
                let maximumCount = bytes.starts(with: Data("ID3".utf8)) ? 3 : 8
                let footers = try tc.draw(
                    .array(of: .bool(), count: 1...maximumCount),
                    named: "headers, by whether they have a footer"
                )
                let size = try tc.draw(
                    .oneOf(.element(of: [0, 1, 127, 128, 16_383, 16_384]), .int(in: 0...40_000)),
                    named: "size"
                )
                let fill = try tc.draw(.bytes(count: 1...16), named: "content")
                let version: UInt8 = try tc.draw(.integer(in: 1...0x1F), named: "version")
                let flags = try tc.draw(.bytes(count: 2...2), named: "revision and flags")
                // A signature far from the start of a file can be inside the header
                let inside = try tc.draw(
                    .optional(.element(of: FileTypeDefinition.all)),
                    named: "definition inside"
                )
                let signature = try inside?.signature.draw(tc).dropFirst(10) ?? []

                let content = (signature + (0..<size).map { fill[$0 % fill.count] }).prefix(size)
                let header = id3Part("ID3", version: version, flags: flags, size: size) + content
                let footer = id3Part("3DI", version: version, flags: flags, size: size)
                let headers = footers.reduce(Data()) { $0 + header + ($1 ? footer : Data()) }

                let isLateMP3 =
                    try !bytes.starts(with: Data("ID3".utf8))
                    && hasLateMP3Audio(ByteSection(ByteReader(bytes))).get()
                let type = FileType.detect(in: bytes) ?? (isLateMP3 ? FileTypeDefinition.mp3 : nil)
                #expect(FileType.detect(in: headers + bytes) == type)
                try tc.event(
                    type == nil ? "unknown" : type?.mimeGroup == .audio ? "audio" : "other"
                )
            }
        }

        /// A part is no ID3 header if its version is not valid, or if it is longer than the file. The
        /// library does not skip it, so the audio after it does not count. If a complete file ends
        /// inside a header that has the pattern of the standard, it is an MP3 file.
        /// Safety. Rejection.
        @Test(.hegel(testCases: 1_000))
        func aWrongID3HeaderHidesTheType() throws {
            try property(reaching: ["wrong version", "too long", "cut MP3"]) { tc in
                let count = try tc.draw(.int(in: 0...2_000), named: "bytes of content")
                let flags = try tc.draw(.bytes(count: 2...2), named: "revision and flags")
                // Late audio also does not count
                let audio = try tc.draw(
                    .element(of: [Data("fLaC".utf8), MP3Frame().bytes + MP3Frame().bytes]),
                    named: "audio"
                )
                let isTooLong = try tc.draw(.bool(), named: "is too long")
                let version: UInt8 = try tc.draw(
                    isTooLong
                        ? .integer(in: 1...0x1F) : .oneOf(.just(0), .integer(in: 0x20...0xFF)),
                    named: "version"
                )
                let size = try tc.draw(
                    isTooLong ? .int(in: count + audio.count + 1...0xFFF_FFFF) : .just(count),
                    named: "size"
                )
                let header = id3Part("ID3", version: version, flags: flags, size: size)
                let file = header + Data(count: count) + audio

                let isCutMP3 = isTooLong && (2...4).contains(version) && flags[0] < 0xFF
                let reader = ByteReader(file)
                for groups in [nil, [.audio], [.image, .audio]] as [[FileTypeMIMEGroup]?] {
                    #expect(
                        FileType.type(of: reader, matching: groups, isComplete: false)
                            == .success(nil)
                    )
                    #expect(
                        FileType.type(of: reader, matching: groups, isComplete: true)
                            == .success(isCutMP3 ? FileTypeDefinition.mp3 : nil)
                    )
                }
                #expect(
                    FileType.type(of: reader, matching: [.image], isComplete: true) == .success(nil)
                )
                try tc.event(isCutMP3 ? "cut MP3" : isTooLong ? "too long" : "wrong version")
            }
        }

        /// Returns an ID3 footer, or an ID3 header without its content.
        private func id3Part(_ name: String, version: UInt8, flags: [UInt8], size: Int) -> Data {
            // Each byte of the size uses only seven bits
            Data(name.utf8) + [version] + flags
                + [21, 14, 7, 0].map { UInt8(size >> $0 & 0x7F) }
        }

        /// Bytes with one wrong byte in a necessary part of a signature do not have the signature.
        /// Safety. Rejection.
        @Test(.hegel(testCases: 3_000))
        func oneWrongByteIsNoSignature() throws {
            let signatures = FileTypeDefinition.all.map(\.signature)
                .filter { !$0.necessaryBytes.isEmpty }
            try property { tc in
                let signature = try tc.draw(.element(of: signatures), named: "signature")
                let part = try tc.draw(.element(of: signature.necessaryBytes), named: "part")
                let place = try tc.draw(.int(in: 0...part.bytes.count - 1), named: "wrong byte")
                let change: UInt8 = try tc.draw(.integer(in: 1...255), named: "changed bits")
                let rest = try tc.draw(.bytes(count: 0...40), named: "rest")

                var bytes = try signature.draw(tc) + rest
                bytes[part.offset + place] ^= change
                let hasSignature = signature.matches(bytes.span.bytes)
                #expect(!hasSignature)
            }
        }

        /// The bytes that a signature describes have it. The type is that of the first definition
        /// that has the signature and recognizes the file.
        /// Safety. Model: the definitions one by one.
        @Test(.hegel(testCases: 3_000))
        func signaturesGiveTheirType() throws {
            try property(reaching: [
                "this definition", "an earlier definition", "a check decides",
            ]) { tc in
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
                let type = try definitions.type(of: section, isComplete: false).get()
                let found = definitions.filter { $0.signature.matches(bytes.span.bytes) }
                    .compactMap { try? $0.type(of: section).get() }
                #expect(type == found.first)
                // A tar header has a checksum, but its definition reads no more than the signature
                // needs
                if definition.requirement == .prefix(definition.signature.length),
                    definition.types.first?.type != .tar
                {
                    #expect(
                        try [definition].type(of: section, isComplete: false).get()
                            == definition.types.first
                    )
                    try tc.event(
                        type == definition.types.first ? "this definition" : "an earlier definition"
                    )
                } else {
                    try tc.event("a check decides")
                }
            }
        }
    }

#endif
