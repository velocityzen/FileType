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
        #expect(FileType.type(of: reader, matching: [.image], isComplete: false) == .success(nil))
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
        // Without that chunk, the signature still shows that the file is a PNG
        for count in [8, 9, headerEnd - 1] {
            #expect(FileType.detect(in: data.prefix(count))?.type == .png, "\(count) bytes")
        }
        #expect(FileType.detect(in: data.prefix(7)) == nil)
    }

    @Test("a PNG with a damaged chunk before its pixels is a PNG")
    func damagedPNG() throws {
        for name in ["fixture.png", "fixture.apng"] {
            // The length of the first chunk is much too large
            let file = try Fixtures.data(named: name)
            let data = file.prefix(8) + [0x7F] + file.dropFirst(9)
            #expect(FileType.detect(in: data)?.type == .png)
            #expect(FileType.detect(in: data, matching: .image)?.type == .png)
            #expect(FileType.detect(in: data, matching: .audio) == nil)
        }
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

    private static let textFiles: [(String, FileTypeExtension)] = [
        ("<MPD xmlns=\"urn:mpeg:dash:schema:mpd:2011\"/>", .mpd),
        ("\n <?xml version=\"1.0\"?>\n<!-- a <MPX> --><!DOCTYPE MPD>\n<dash:MPD>", .mpd),
        ("<SmoothStreamingMedia MajorVersion=\"2\">", .ism),
        ("#EXTM3U\r\n#EXT-X-VERSION:3\r\n", .m3u),
        ("#extm3u\n#ext-x-version:3\n", .m3u),
        ("<svg xmlns=\"http://www.w3.org/2000/svg\"/>", .svg),
        ("\n<!-- it's an <html> --><s:svg>", .svg), ("<svg>", .svg),
        (
            "<?xml version=\"1.0\"?>\n<!DOCTYPE svg PUBLIC \"-//W3C//DTD SVG 1.1//EN\" 'x'><svg>",
            .svg
        ),
        // A declaration can contain other declarations, and each kind of text can contain marks
        ("<!DOCTYPE svg [ <!ENTITY a \"]>'\"> <!ENTITY b '\">'> ]><svg>", .svg),
        ("<!DOCTYPE svg [ <!-- it's > <x> --> <?a \"> ?> <!ENTITY a 'b'>]> <svg>", .svg),
        // The mark at the start of a comment is not a part of its end
        ("<!-->--><svg>", .svg), ("<!DOCTYPE svg [<!-->\"-->]><svg>", .svg),
        ("<!DOCTYPE MPD [<!ENTITY a \"b\">]><MPD>", .mpd),
    ]

    @Test("a text file is recognized in each encoding", arguments: textFiles)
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
        "other text has no type",
        arguments: [
            "", " ", "<", "<?xml", "<!-- MPD", "<MPDX>", "<a><MPD>", "MPD", "#EXTM3U",
            "#EXTM3U\n#EXTINF:1,a\na.mp3", " x #EXTM3U #EXT-X-", "<svgs>", "<SVG>", "<!-- <svg>",
            "<!DOCTYPE html><html><svg>", "<!DOCTYPE svg>", "<!DOCTYPE svg [<!ENTITY a 'b'> <svg>",
            "<!x:svg", "<?x:svg", "<!--x:svg", "<!DOCTYPE svg \"> <svg>",
            "<!DOCTYPE svg [<!-- ]><svg>",
        ]
    )
    func otherText(text: String) {
        #expect(FileType.detect(in: Data(text.utf8)) == nil)
    }

    @Test("a character that the end of the start cuts is no error", arguments: 0...3)
    func cutCharacter(offset: Int) {
        // The comment ends after the start that a detection reads, so the element is before it
        let start = "<MPD><!--"
        let padding = String(repeating: " ", count: TextFile.startSize - start.count - offset)
        let text = start + padding + "😀 --></MPD>"
        #expect(FileType.detect(in: Data(text.utf8))?.type == .mpd)
    }

    @Test("many comments in a manifest do not use up the stack")
    func manyComments() {
        let text = String(repeating: "<!>", count: TextFile.startSize / 3)
        #expect(TextFile.kinds(in: ByteSection(ByteReader(Data(text.utf8)))) == .success(nil))
    }

    // MARK: Files that start like another type

    @Test(
        "the name of the first file does not hide a tar archive",
        arguments: [
            "BMP/", "GIF/", "GIF89a", "MZ", "MZ.txt", "%PDF-notes.txt", "%!PS", "BZh91AY&SY", "PK",
            "ID3", "ID3/", "RIFF1234WAVE", "The free book.txt", "SQLite format 3", "#EXTM3U",
        ],
        ["ustar", "ustar  "]
    )
    func tarArchiveWithName(name: String, signature: String) {
        #expect(
            FileType.detect(in: Self.tarArchive(name: name, signature: signature))?.type == .tar
        )
    }

    @Test(
        "the name of the first file does not hide an old tar archive",
        arguments: ["BMP/", "BMP/picture.bmp", "GIF/", "MZ", "MZ.txt", "BZh.txt", "SQLite.md", "G"]
    )
    func oldTarArchiveWithName(name: String) {
        #expect(FileType.detect(in: Self.tarArchive(name: name, signature: ""))?.type == .tar)
    }

    @Test("the signature of a tar archive is not enough without the checksum")
    func tarSignatureWithoutChecksum() {
        var file = Self.tarArchive(name: "GIF89a", signature: "ustar")
        file[150] ^= 1
        #expect(FileType.detect(in: file)?.type == .gif)
    }

    /// Returns a tar archive with one empty file.
    private static func tarArchive(name: String, signature: String) -> Data {
        var header = Data(count: 512)
        header.replaceSubrange(0..<name.utf8.count, with: Data(name.utf8))
        header.replaceSubrange(257..<257 + signature.utf8.count, with: Data(signature.utf8))
        header.replaceSubrange(148..<156, with: Data(repeating: 0x20, count: 8))
        let checksum = String(header.reduce(0) { $0 + Int($1) }, radix: 8)
        let digits = String(repeating: "0", count: 6 - checksum.count) + checksum + "\0 "
        header.replaceSubrange(148..<156, with: Data(digits.utf8))
        return header + Data(count: 1_024)
    }

    @Test(
        "a text does not have the type of a file that starts with the same letters",
        arguments: [
            "BMW sells more cars this year than in the year before.",
            "GIF is an image format. The most common version is GIF89a.",
            "MZ is short for Mark Zbikowski, who worked on this format for many years.",
            "BZh is the start of a file.", "%!TEX root = main.tex\n\\section{A}",
            "The free encyclopedia", "The wide river", "And skip this part.",
            "MAC addresses have 48 bits.",
            "SQLite is a small database.", "`가나다` is a text in Korean.",
            "G" + String(repeating: "a", count: 187) + "G is not a video."
                + String(repeating: "a", count: 200),
        ]
    )
    func textsHaveNoType(text: String) {
        #expect(FileType.detect(in: Data(text.utf8)) == nil)
    }

    @Test(
        "without its trailer, a disk image has the type of its first part",
        arguments: [
            ("fixture-udbz.dmg", .bz2), ("fixture-ulmo.dmg", .xz), ("fixture-ulfo.dmg", nil),
            ("fixture-udro.dmg", nil),
        ] as [(String, FileTypeExtension?)]
    )
    func disksWithoutTrailer(name: String, expected: FileTypeExtension?) throws {
        let image = try Fixtures.data(named: name)
        #expect(FileType.detect(in: image.dropLast(512))?.type == expected)
    }

    @Test(
        "a disk image can start with the header of each compression level",
        arguments: [0x01, 0x5E, 0x9C, 0xDA] as [UInt8]
    )
    func compressionLevels(level: UInt8) throws {
        let image = try Fixtures.data(named: "fixture.dmg")
        let data = Data([0x78, level]) + image.dropFirst(2)
        #expect(FileType.detect(in: data)?.type == .dmg)
        #expect(FileType.detect(in: data.dropLast(512)) == nil)
    }

    @Test("a text about disk images is not one")
    func trailerNameInText() {
        let text = String(repeating: "a", count: 600) + "koly"
        #expect(FileType.detect(in: Data((text + String(repeating: "a", count: 508)).utf8)) == nil)
    }

    @Test("only a file with the trailer of a disk image is one")
    func diskImages() throws {
        let image = try Fixtures.data(named: "fixture.dmg")
        #expect(FileType.detect(in: image)?.type == .dmg)
        // Data that zlib compressed can start with the same two bytes
        #expect(FileType.detect(in: image.dropLast(512)) == nil)
        #expect(FileType.detect(in: Data([0x78, 0x01])) == nil)
    }

    @Test(
        "an icon or a cursor has 1 to 255 images",
        arguments: [
            ([1, 0], true), ([6, 0], true), ([255, 0], true),
            // The offset of the data in a resource file, as a big-endian number
            ([0, 0], false), ([0, 2], false), ([1, 2], false), ([], false), ([1], false),
        ] as [([UInt8], Bool)]
    )
    func icons(number: [UInt8], isImage: Bool) {
        let rest = number.count == 2 ? Data([0x10, 0x10]) + Data(count: 20) : Data()
        let icon = Data([0, 0, 1, 0] + number) + rest
        let cursor = Data([0, 0, 2, 0] + number) + rest
        #expect(FileType.detect(in: icon)?.type == (isImage ? .ico : nil))
        #expect(FileType.detect(in: cursor)?.type == (isImage ? .cur : nil))
    }

    @Test("a resource file is not an icon")
    func resourceFile() {
        // The offsets and the sizes of the data and of the map, and then space for the system
        let header = [0x100, 0x210, 0x110, 0x8F].reduce(Data()) { data, number in
            data + withUnsafeBytes(of: UInt32(number).bigEndian) { Data($0) }
        }
        #expect(FileType.detect(in: header + Data(count: 655)) == nil)
    }

    @Test("detects programs with any start of their code")
    func programs() {
        // Linux kernels for UEFI have code in the first bytes, and the offset of the PE header
        let kernel = Data([0x4D, 0x5A, 0x00, 0x91]) + Data(count: 56) + Data([0x40, 0, 0, 0])
        #expect(FileType.detect(in: kernel)?.type == .exe)
        // An old program for DOS can have fewer bytes than that offset
        let program = Data([0x4D, 0x5A, 0x1F, 0x00, 0x01, 0x00]) + Data(count: 25)
        #expect(FileType.detect(in: program)?.type == .exe)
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

    @Test("an ID3 footer needs a header before it")
    func footerWithoutHeader() {
        let footer = Data("3DI".utf8) + [4, 0, 0x10, 0, 0, 0, 20]
        #expect(FileType.detect(in: footer + Data("fLaC".utf8)) == nil)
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
        #expect(FileType.type(of: reader, matching: nil, isComplete: false) == .success(nil))
        #expect(readBytes < 40_000)
    }

    @Test("a damaged file cannot make a check read more than the limit")
    func circles() {
        // A PNG with one million empty chunks
        let chunk = Data([0, 0, 0, 0]) + Data("tEXt".utf8) + Data(count: 4)
        var png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        for _ in 0..<1_000_000 { png += chunk }
        // The check finds an animation only if it reads all chunks before it
        let animation = chunk.prefix(4) + Data("acTL".utf8)
        #expect(FileType.detect(in: png + animation)?.type == .png)
        #expect(FileType.detect(in: png.prefix(12 * 1_000 + 8) + animation)?.type == .apng)
    }
}
