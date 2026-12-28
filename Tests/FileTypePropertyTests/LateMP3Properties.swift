// Hegel runs on macOS and Linux only
#if os(macOS) || os(Linux)

    import Bytes
    import Foundation
    import HegelTesting
    import SampleFiles
    import Testing

    @testable import FileType

    @Suite("Late MP3 properties", .hegel)
    struct LateMP3Properties {
        private static let frame = Gen<MP3Frame> { tc in
            MP3Frame(
                try tc.draw(.element(of: MP3Frame.Version.allCases), named: "version"),
                bitRate: try tc.draw(.int(in: 1...14), named: "bit rate"),
                sampleRate: try tc.draw(.int(in: 0...2), named: "sample rate"),
                isLonger: try tc.draw(.bool(), named: "is longer")
            )
        }

        /// An ID3 header without content.
        private static let id3Header = Data("ID3".utf8) + [3, 0, 0, 0, 0, 0, 0]

        /// Two frames in a row are MP3 audio if they start in the first 4 KB after an ID3 header,
        /// and if no definition matches the bytes before them. A search in the group finds the same.
        /// Safety. Metamorphic: the type of the bytes without the header.
        @Test(.hegel(testCases: 3_000))
        func audioCanStartLate() throws {
            try property(reaching: ["late audio", "too late", "another type"]) { tc in
                let frame = try tc.draw(Self.frame, named: "frame")
                let seed = try tc.draw(.bytes(count: 1...40), named: "extra bytes")
                let count = try tc.draw(
                    .oneOf(.int(in: 1...20), .int(in: 0...5_000)),
                    named: "number of extra bytes"
                )
                let extra = Data((0..<count).map { seed[$0 % seed.count] })
                try tc.assume(!extra.starts(with: Data("ID3".utf8)))
                try tc.assume(!extra.starts(with: Data("3DI".utf8)))
                // Such bytes can be a part of another frame
                try tc.assume(!extra.contains(0xFF))

                let content = extra + frame.bytes + frame.bytes
                let other = FileType.detect(in: content)
                let isInReach = count + frame.size + frame.header.count <= lateMP3SearchSize
                let expected = other ?? (isInReach ? FileTypeDefinition.mp3 : nil)
                #expect(FileType.detect(in: Self.id3Header + content) == expected)
                #expect(
                    FileType.detect(in: Self.id3Header + content, matching: .audio)
                        == expected.flatMap { $0.mimeGroup == .audio ? $0 : nil }
                )
                try tc.event(
                    other != nil ? "another type" : isInReach ? "late audio" : "too late"
                )
            }
        }

        /// A frame is no audio if one of the fixed bits in the header after it is wrong.
        /// Safety. Rejection.
        @Test(.hegel(testCases: 2_000))
        func oneFrameIsNoAudio() throws {
            try property { tc in
                let frame = try tc.draw(Self.frame, named: "frame")
                // The sync bits, the version, the layer and the sample rate
                let bits = Array(0...14) + [20, 21]
                let wrongBit = try tc.draw(.element(of: bits), named: "wrong bit")
                var header = [UInt8](frame.header)
                header[wrongBit / 8] ^= 0x80 >> UInt8(wrongBit % 8)

                let content = Data([0]) + frame.bytes + header + Data(count: 600)
                #expect(try !hasLateMP3Audio(ByteSection(ByteReader(content))).get())
                #expect(FileType.detect(in: Self.id3Header + content) == nil)
            }
        }
    }

#endif
