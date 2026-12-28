import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

/// Tests for MP3 files with extra bytes between the ID3 header and the audio.
@Suite("Late MP3 audio")
struct LateMP3Tests {
    /// Returns an ID3 header with zeros as its content.
    ///
    /// - Parameters:
    ///   - content: The number of bytes of content.
    ///   - size: The four bytes with the size, or `nil` for the correct size.
    private static func id3Header(content: Int = 20, size: [UInt8]? = nil) -> Data {
        Data("ID3".utf8) + [3, 0, 0] + (size ?? [0, 0, UInt8(content >> 7), UInt8(content & 0x7F)])
            + Data(count: content)
    }

    private static let twoFrames = MP3Frame().bytes + MP3Frame().bytes

    @Test("finds audio after extra bytes", arguments: [0, 1, 10, 417, 3_000])
    func extraBytes(count: Int) {
        for byte: UInt8 in [0x00, 0x20, 0xFF] {
            let file = Self.id3Header() + Data(repeating: byte, count: count) + Self.twoFrames
            #expect(FileType.detect(in: file)?.type == .mp3, "\(byte)")
            #expect(FileType.detect(in: file, matching: .audio)?.type == .mp3, "\(byte)")
            #expect(FileType.detect(in: file, matching: [.image, .video]) == nil, "\(byte)")
        }
    }

    @Test(
        "finds the audio of a real file after an extra byte",
        arguments: [
            // The ID3 header of the first file has 371 bytes. The other file does not have one.
            ("fixture.mp3", 371), ("fixture-ffe3.mp3", 0),
        ]
    )
    func realFiles(name: String, headerSize: Int) throws {
        let audio = try Fixtures.data(named: name).dropFirst(headerSize)
        #expect(FileType.detect(in: Self.id3Header() + [0x20] + audio)?.type == .mp3)
        #expect(FileType.detect(in: [0x20] + audio) == nil)
    }

    @Test("reads 4 KB after the header, and the stated prefix is enough")
    func limit() throws {
        let frames = MP3Frame().size + 4
        let file = { (extra: Int) in Self.id3Header() + Data(count: extra) + Self.twoFrames }
        let mostExtraBytes = 4_096 - frames
        #expect(FileType.detect(in: file(mostExtraBytes))?.type == .mp3)
        #expect(FileType.detect(in: file(mostExtraBytes + 1)) == nil)

        #expect(FileType.dataRequirement(for: .mp3) == .prefix(4_096))
        // The size of the header comes on top of the prefix
        let prefix = file(mostExtraBytes).prefix(Self.id3Header().count + 4_096)
        #expect(FileType.detect(in: prefix)?.type == .mp3)
        #expect(FileType.detect(in: prefix.dropLast()) == nil)
        guard case .prefix(let count) = FileType.dataRequirement(for: .audio) else {
            return
        }
        #expect(count >= 4_096)
    }

    @Test("does not look for late audio without an ID3 header", arguments: [1, 10])
    func noHeader(count: Int) {
        #expect(FileType.detect(in: Data(count: count) + Self.twoFrames) == nil)
    }

    @Test("does not look for audio inside an ID3 header with a wrong size")
    func wrongSize() {
        // This content looks like audio, as a cover image can
        let content = Data(count: 30) + Self.twoFrames
        let tooLong = Self.id3Header(content: 0, size: [0, 0, 0x7F, 0x7F]) + content
        #expect(FileType.detect(in: tooLong) == nil)
        // A program wrote a usual number of 132, and not seven bits in each byte. The library reads
        // it as 4, like the valid size below.
        let otherNumber = Self.id3Header(content: 0, size: [0, 0, 0, 0x84]) + content
        #expect(FileType.detect(in: otherNumber) == nil)
        let valid = Self.id3Header(content: 0, size: [0, 0, 0, 0x04]) + content
        #expect(FileType.detect(in: valid)?.type == .mp3)
        // The second header has a wrong size
        #expect(FileType.detect(in: Self.id3Header() + tooLong) == nil)
        #expect(FileType.detect(in: Self.id3Header() + otherNumber) == nil)
        #expect(FileType.detect(in: Self.id3Header() + valid)?.type == .mp3)
    }

    @Test("other data after an ID3 header is no audio")
    func otherData() {
        let frame = MP3Frame()
        let others = [
            // Only one frame
            frame.bytes, frame.bytes + Data(count: 500), frame.header + frame.header,
            // The second header is one byte too early or too late
            frame.bytes.dropLast() + frame.bytes, frame.bytes + [0] + frame.bytes,
            // The second frame has another version or another sample rate
            frame.bytes + MP3Frame(.version2).bytes, frame.bytes + MP3Frame(sampleRate: 1).bytes,
            Data(count: 600), Data(repeating: 0xFF, count: 600), Data("Some text".utf8),
        ]
        for other in others {
            #expect(
                FileType.detect(in: Self.id3Header() + [0] + other) == nil,
                "\(other.count) bytes"
            )
        }
    }

    @Test("a frame can have another bit rate than the one before it")
    func variableBitRate() {
        let frames = MP3Frame(bitRate: 1, isLonger: true).bytes + MP3Frame(bitRate: 14).bytes
        #expect(FileType.detect(in: Self.id3Header() + [0] + frames)?.type == .mp3)
    }

    @Test(
        "knows the size of a frame",
        arguments: [
            (0xFFFB_9064, 417), (0xFFFB_9264, 418), (0xFFFB_E464, 960), (0xFFFB_1064, 104),
            (0xFFFA_E864, 1_440), (0xFFF3_8064, 208), (0xFFF3_1464, 24), (0xFFF3_E864, 720),
            (0xFFE3_4864, 288), (0xFFE3_E864, 1_440), (0xFFE3_1064, 52),
        ] as [(UInt32, Int)]
    )
    func frameSizes(header: UInt32, size: Int) {
        let header = withUnsafeBytes(of: header.bigEndian) { Data($0) }
        let file = { (size: Int) in
            Self.id3Header() + [0] + header + Data(count: size - 4) + header
        }
        #expect(FileType.detect(in: file(size))?.type == .mp3)
        #expect(FileType.detect(in: file(size - 1)) == nil)
        #expect(FileType.detect(in: file(size + 1)) == nil)
    }

    @Test(
        "a header with a value that is not valid is no frame",
        arguments: [
            // The sync bits, the version, another layer, both ends of the bit rates, the sample rate
            0xFFDB_9064, 0xFFEB_9064, 0xFFF9_9064, 0xFFFD_9064, 0xFFFF_9064, 0xFFFB_0064,
            0xFFFB_F064, 0xFFFB_9C64,
        ] as [UInt32]
    )
    func wrongHeaders(header: UInt32) {
        let header = withUnsafeBytes(of: header.bigEndian) { Data($0) }
        // The second header is at each place at which it can be
        let content = (1...20).map { _ in header }.reduce(Data(), +)
        #expect(FileType.detect(in: Self.id3Header() + [0] + content + Data(count: 2_000)) == nil)
    }

    @Test("a type that a definition finds comes before late audio")
    func otherTypes() {
        let xml = Data("<?xml version=\"1.0\"?>".utf8)
        let file = Self.id3Header() + xml + Self.twoFrames
        #expect(FileType.detect(in: file)?.type == .xml)
        #expect(FileType.detect(in: file, matching: .audio) == nil)
        #expect(FileType.detect(in: file, matching: .application)?.type == .xml)
    }
}
