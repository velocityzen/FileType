import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

/// Tests for the checks, which read more of a file than its signature.
@Suite("Checks")
struct CheckTests {
    // MARK: Illustrator

    private func pdf(size: Int, privateDataAt offset: Int? = nil) -> Data {
        var data = Data("%PDF-1.7\n".utf8) + Data(repeating: 0x20, count: size - 9)
        if let offset {
            data.replaceSubrange(offset..<offset + 13, with: Data("AIPrivateData".utf8))
        }
        return data
    }

    @Test(
        "the private data of Illustrator can be anywhere after the first lines",
        arguments: [
            (1_349, .pdf), (1_350, .ai), (1_350 + 65_536 - 6, .ai), (20_000_000 - 13, .ai),
        ] as [(Int, FileTypeExtension)]
    )
    func illustrator(offset: Int, expected: FileTypeExtension) {
        // The file is larger than the limit of 16 MB for the other checks
        #expect(
            FileType.detect(in: pdf(size: 20_000_000, privateDataAt: offset))?.type == expected
        )
    }

    @Test("a PDF without private data is a PDF, also if it is short", arguments: [9, 1_400])
    func plainPDF(size: Int) {
        #expect(FileType.detect(in: pdf(size: size))?.type == .pdf)
    }

    @Test("a search for images does not search a PDF to its end")
    func imagesInAPDF() {
        let bytes = Array(pdf(size: 1_000_000))
        var readBytes = 0
        let reader = ByteReader(size: bytes.count) { span, offset in
            readBytes += span.freeCapacity
            for index in offset..<offset + span.freeCapacity {
                span.append(bytes[index])
            }
            return .success(())
        }
        #expect(FileType.type(of: reader, matching: [.image]) == .success(nil))
        #expect(readBytes < 4_096)
    }

    // MARK: PNG

    @Test(
        "a PNG that ends in the middle of the decisive chunk has a type",
        arguments: [("fixture.png", .png), ("fixture.apng", .apng)]
            as [(String, FileTypeExtension)]
    )
    func cutPNG(name: String, expected: FileTypeExtension) throws {
        let data = try Fixtures.data(named: name)
        // In both files, the header of the decisive chunk ends here
        let headerEnd = 41
        for count in [headerEnd, headerEnd + 1, headerEnd + 11, headerEnd + 100, data.count] {
            #expect(FileType.detect(in: data.prefix(count))?.type == expected, "\(count) bytes")
        }
        #expect(FileType.detect(in: data.prefix(headerEnd - 1)) == nil)
    }

    // MARK: asar

    private func asar(header: String, size: Int? = nil) -> Data {
        let size = UInt32(size ?? header.utf8.count)
        return Data([4, 0, 0, 0]) + Data(count: 8)
            + withUnsafeBytes(of: size.littleEndian) { Data($0) } + Data(header.utf8)
    }

    @Test("the header of an asar archive has a list of files")
    func asarHeader() {
        #expect(FileType.detect(in: asar(header: "{\"files\":{\"a\":{}}}"))?.type == .asar)
        #expect(FileType.detect(in: asar(header: "{\"folders\":{}}")) == nil)
        #expect(FileType.detect(in: asar(header: "[\"files\"]")) == nil)
        #expect(FileType.detect(in: asar(header: "{\"files\":{}}", size: 100)) == nil)
        #expect(FileType.detect(in: asar(header: "{\"files\":{}}", size: Int(UInt32.max))) == nil)
    }

    @Test("the header of an asar archive has a limit of 8 MB")
    func asarLimit() {
        let header = { (size: Int) in
            let start = "{\"files\":{}"
            return start + String(repeating: " ", count: size - start.count - 1) + "}"
        }
        let limit = 8 * 1024 * 1024
        #expect(FileType.detect(in: asar(header: header(limit)))?.type == .asar)
        #expect(FileType.detect(in: asar(header: header(limit + 1))) == nil)
    }

    // MARK: Text formats

    private static let manifests: [(String, FileTypeExtension)] = [
        ("<MPD xmlns=\"urn:mpeg:dash:schema:mpd:2011\"/>", .mpd),
        ("\n <?xml version=\"1.0\"?>\n<!-- a <MPX> --><!DOCTYPE MPD>\n<dash:MPD>", .mpd),
        ("<SmoothStreamingMedia MajorVersion=\"2\">", .ism),
        ("#EXTM3U\r\n#EXT-X-VERSION:3\r\n", .m3u),
        ("#extm3u\n#ext-x-version:3\n", .m3u),
    ]

    @Test("a manifest is recognized in each encoding", arguments: manifests)
    func encodings(text: String, expected: FileTypeExtension) {
        let little = Data(utf16Bytes(of: text, order: .littleEndian)),
            big = Data(utf16Bytes(of: text, order: .bigEndian))
        for bytes in [
            Data(text.utf8), Data([0xEF, 0xBB, 0xBF]) + Data(text.utf8),
            Data([0xFF, 0xFE]) + little, Data([0xFE, 0xFF]) + big,
        ] {
            #expect(FileType.detect(in: bytes)?.type == expected, "\(Array(bytes.prefix(4)))")
        }
    }

    @Test(
        "other text is no manifest",
        arguments: [
            "", " ", "<", "<?xml", "<!-- MPD", "<MPDX>", "<a><MPD>", "MPD", "#EXTM3U",
            "#EXTM3U\n#EXTINF:1,a\na.mp3", " x #EXTM3U #EXT-X-",
        ]
    )
    func otherText(text: String) {
        let bytes = Data(text.utf8)
        #expect(manifestType(of: ByteSection(ByteReader(bytes))) == .success(nil))
    }

    @Test("a character that the end of the start cuts is no error", arguments: 0...3)
    func cutCharacter(offset: Int) {
        // The comment ends after the start that a detection reads, so the element is before it
        let start = "<MPD><!--"
        let padding = String(repeating: " ", count: manifestStartSize - start.count - offset)
        let text = start + padding + "😀 --></MPD>"
        #expect(FileType.detect(in: Data(text.utf8))?.type == .mpd)
    }

    @Test("many comments in a manifest do not use up the stack")
    func manyComments() {
        let text = String(repeating: "<!>", count: manifestStartSize / 3)
        #expect(manifestType(of: ByteSection(ByteReader(Data(text.utf8)))) == .success(nil))
    }

    // MARK: Cost

    @Test(
        "the signature of another format inside an ID3 header does not count",
        arguments: [(34, "SCRM"), (118, "DICM"), (50, "BOOKMOBI")]
    )
    func signatureInAnID3Header(offset: Int, signature: String) {
        let content = Data(count: offset) + Data(signature.utf8) + Data(count: 100)
        let header = Data("ID3".utf8) + [4, 0, 0, 0, 0, 1, UInt8(content.count - 128)] + content
        let audio = Data([0xFF, 0xFB, 0x90, 0x64]) + Data(count: 100)
        #expect(FileType.detect(in: header) == nil)
        #expect(FileType.detect(in: header + audio)?.type == .mp3)
    }

    @Test(
        "an audio file can have several ID3 headers and footers",
        arguments: [["ID3", "ID3"], ["ID3", "3DI"], ["ID3", "3DI", "ID3", "3DI"]]
    )
    func severalID3Headers(parts: [String]) {
        let tags = parts.reduce(Data()) { tags, name in
            // A footer has the same form as a header, but no content follows it
            tags + Data(name.utf8) + [4, 0, 0x10, 0, 0, 0, 20]
                + Data(count: name == "ID3" ? 20 : 0)
        }
        let mp3 = Data([0xFF, 0xFB, 0x90, 0x64]) + Data(count: 100)
        #expect(FileType.detect(in: tags + mp3)?.type == .mp3)
        #expect(FileType.detect(in: tags + Data("fLaC".utf8))?.type == .flac)
        #expect(FileType.detect(in: tags) == nil)
    }

    @Test("many ID3 headers do not make a detection read the whole file")
    func manyID3Headers() {
        let header = Data("ID3".utf8) + [4, 0, 0, 0, 0, 0, 0]
        let bytes = Array(repeatElement(header, count: 100_000).joined())
        var readBytes = 0
        let reader = ByteReader(size: bytes.count) { span, offset in
            readBytes += span.freeCapacity
            for index in offset..<offset + span.freeCapacity {
                span.append(bytes[index])
            }
            return .success(())
        }
        #expect(FileType.type(of: reader, matching: nil) == .success(nil))
        #expect(readBytes < 40_000)
    }

    @Test("a damaged file cannot make a check read more than the limit")
    func circles() {
        // A PNG with one million empty chunks
        let chunk = Data([0, 0, 0, 0]) + Data("tEXt".utf8) + Data(count: 4)
        var png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        for _ in 0..<1_000_000 { png += chunk }
        #expect(FileType.detect(in: png) == nil)
        #expect(
            FileType.detect(in: png.prefix(12 * 1_000 + 8) + chunk.prefix(4) + Data("IDAT".utf8))?
                .type == .png
        )
    }
}
