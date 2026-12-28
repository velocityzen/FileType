import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

/// Tests for MP3 files that end inside their ID3 header.
@Suite("Cut MP3 files")
struct CutMP3Tests {
    /// Returns the type of the bytes as a complete file.
    private func type(
        ofFile bytes: Data,
        matching groups: [FileTypeMIMEGroup]? = nil
    ) -> FileTypeExtension? {
        try? FileType.type(of: ByteReader(bytes), matching: groups, isComplete: true).get()?.type
    }

    @Test("a file that ends inside its cover image is an MP3")
    func cutCover() throws {
        // The header has a size of 2,058 bytes
        let cover = Data([0xFF, 0xD8, 0xFF, 0xE0]) + Data(count: 2_044)
        let header = Data("ID3".utf8) + [3, 0, 0, 0, 0, 0x10, 0] + cover
        let audio = MP3Frame().bytes + MP3Frame().bytes
        for count in 10..<header.count {
            #expect(type(ofFile: header.prefix(count)) == .mp3, "\(count) bytes")
            // The first part of a file says nothing about the audio
            #expect(FileType.detect(in: header.prefix(count)) == nil, "\(count) bytes")
        }
        #expect(type(ofFile: header + audio) == .mp3)

        try withTemporaryFile(header.prefix(1_000)) { url in
            #expect(try FileType.read(from: url).get()?.type == .mp3)
            #expect(try FileType.read(from: url, matching: [.audio]).get()?.type == .mp3)
            #expect(try FileType.read(from: url, matching: [.image]).get() == nil)
            let fileHandle = try FileHandle(forReadingFrom: url)
            defer { try? fileHandle.close() }
            #expect(try FileType.read(from: fileHandle).get()?.type == .mp3)
        }
    }

    @Test("a cut download of a sample is an MP3")
    func cutSample() throws {
        let sample = try Fixtures.data(named: "fixture.mp3")
        #expect(type(ofFile: sample.prefix(200)) == .mp3)
    }

    @Test("the second header can also end too early")
    func secondHeader() {
        let first = Data("ID3".utf8) + [4, 0, 0, 0, 0, 0, 5] + Data(count: 5)
        let second = Data("ID3".utf8) + [4, 0, 0, 0, 0, 0, 50] + Data(count: 5)
        #expect(type(ofFile: first + second) == .mp3)
        #expect(FileType.detect(in: first + second) == nil)
    }

    @Test("the image in the header does not count")
    func signatureInside() {
        let header = Data("ID3".utf8) + [4, 0, 0, 0, 0, 0x7F, 0x7F]
        // Far from its start, a file can have the signature of a music module
        let module = header + Data(count: 34) + Data("SCRM".utf8) + Data(count: 100)
        #expect(type(ofFile: module) == .mp3)
        #expect(type(ofFile: module, matching: [.audio]) == .mp3)
        #expect(type(ofFile: module, matching: [.image]) == nil)
    }

    @Test(
        "a text is no MP3",
        arguments: [
            "ID3", "ID3 is a format for tags in audio files.", "ID3\tversion\t2.4\n",
            "ID3\nThe tags of an MP3 file", "ID3v2 header of a file",
        ]
    )
    func text(text: String) {
        #expect(type(ofFile: Data(text.utf8)) == nil)
    }

    @Test(
        "a header that the standard does not permit is no MP3",
        arguments: [
            // The version
            [1, 0, 0, 0, 0, 1, 0], [5, 0, 0, 0, 0, 1, 0],
            // The revision
            [4, 0xFF, 0, 0, 0, 1, 0],
            // A byte of the size that uses eight bits
            [4, 0, 0, 0, 0, 1, 0x80], [4, 0, 0, 0x80, 0, 1, 0],
            // The file ends before the size
            [4, 0, 0, 0, 0, 1],
        ] as [[UInt8]]
    )
    func damagedHeader(end: [UInt8]) {
        #expect(type(ofFile: Data("ID3".utf8) + end) == nil)
    }
}
