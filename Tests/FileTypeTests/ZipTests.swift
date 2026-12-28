import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

@Suite("ZIP archives")
struct ZipTests {
    private func section(_ archive: ZipArchive, limit: Int = ByteReader.defaultLimit) -> ByteSection
    {
        ByteSection(ByteReader(archive.bytes, limit: limit))
    }

    // MARK: The entries

    @Test("the directory gives the entries in their order")
    func entriesInOrder() throws {
        let archive = ZipArchive([
            .init("b.txt", "bytes"), .init("ä/", ""), .init("a.txt", "abc", isDeflated: true),
        ])
        let entries = try zipEntries(in: section(archive)).get()

        #expect(entries.map(\.name) == ["b.txt", "ä/", "a.txt"])
        #expect(entries.map(\.uncompressedSize) == [5, 0, 3])
        #expect(entries.map(\.compressionMethod) == [0, 0, 8])
        #expect(entries.map(\.localHeaderOffset) == [0, 40, 73])
    }

    @Test(
        "a comment does not hide the directory",
        arguments: [
            Data("A comment".utf8),
            // A record whose comment does not end at the end of the file
            Data([0x50, 0x4B, 0x05, 0x06]) + Data(repeating: 1, count: 18),
            Data((0..<65_535).map { [0x50, 0x4B, 0x05, 0x06][$0 % 4] }),
        ]
    )
    func comments(comment: Data) throws {
        let archive = ZipArchive([.init("a.txt")], comment: comment)
        // The limit permits two reads at the end and two reads for the entry
        let entries = try zipEntries(
            in: section(archive, limit: 65_557 + 3 * ByteReader.minimumCost)
        ).get()
        #expect(entries.map(\.name) == ["a.txt"])
    }

    @Test("the number of entries does not hide the type", arguments: [2_049, 65_535])
    func numberOfEntries(count: Int) throws {
        // The names in a Java archive have about 60 characters
        let folder = "com/example/library/internal/generated/model/"
        let classes = (1..<count).map { ZipArchive.Entry(folder + "Class\($0).class") }
        // The entry that decides the type is the last one
        let archive = ZipArchive(classes + [.init("META-INF/MANIFEST.MF")]).bytes
        let entries = try zipEntries(in: ByteSection(ByteReader(archive))).get()
        #expect(entries.count == count)
        #expect(FileType.detect(in: archive)?.type == .jar)
    }

    @Test("the read limit also limits the names of the entries")
    func sizeOfTheDirectory() {
        // The names of 300 entries have more than 16 MB
        let name = String(repeating: "a", count: 65_535)
        let archive = ZipArchive(Array(repeating: .init(name), count: 300)).bytes
        #expect(zipEntries(in: ByteSection(ByteReader(archive))) == .failure(.readLimitExceeded))
        #expect(FileType.detect(in: archive)?.type == .zip)
    }

    @Test("an archive without its end has no directory")
    func withoutTheEnd() {
        let bytes = ZipArchive([.init("a.txt", "abc")]).bytes
        for count in 0..<bytes.count {
            let start = ByteSection(ByteReader(bytes.prefix(count)))
            #expect(zipEntries(in: start) == .failure(.damaged), "\(count) bytes")
        }
        #expect(FileType.detect(in: bytes.dropLast())?.type == .zip)
    }

    // MARK: The kinds

    @Test("the names and two texts show the kinds", arguments: [false, true])
    func kinds(isDeflated: Bool) {
        let archive = ZipArchive([
            .init("mimetype", "application/EPUB+zip\n", isDeflated: isDeflated),
            .init(
                "[Content_Types].xml",
                "<Types><Override ContentType=\"application/x.Document.main+xml\"/></Types>",
                isDeflated: isDeflated
            ),
            .init("META-INF/mozilla.rsa"), .init("META-INF/MANIFEST.MF"), .init("classes12.dex"),
            .init("3D/box.model"), .init("Index/Document.iwa"),
        ])
        #expect(
            Zip.kinds(in: section(archive))
                == .success([
                    .mimeType("application/epub+zip"), .mimeType("application/x.document"),
                    .mozillaSignature, .androidProgram, .javaManifest, .model, .pages,
                ])
        )
    }

    /// Returns the start of the main part of an iWork document, with the type of its first object.
    private static func mainPart(_ type: [UInt8]) -> Data {
        Data([0x00, 0x13, 0x00, 0x00, 0x11, 0x40, 0x0E, 0x08, 0x01, 0x12, 0x0A, 0x08] + type)
    }

    @Test(
        "the entries say which iWork app made a document",
        arguments: [
            (["Index/TemplateSlide.iwa"], [0x01], .key),
            // The name in older versions
            (["Index/MasterSlide-1-2.iwa", "Index/Tables/Tile.iwa"], [0x01], .key),
            (["Index/Tables/Tile.iwa"], [0x01], .numbers),
            (["Index/Tables/Tile.iwa"], [0x90, 0x4E], .pages),
            (["Index/Slides.txt", "a/Index/Tables/Tile.iwa"], [0x90, 0x4E], .pages),
        ] as [([String], [UInt8], FileTypeExtension)]
    )
    func iWorkDocuments(others: [String], type: [UInt8], expected: FileTypeExtension) {
        let entries = others.map { ZipArchive.Entry($0) }
        let mainPart = ZipArchive.Entry("Index/Document.iwa", Self.mainPart(type))
        #expect(FileType.detect(in: ZipArchive(entries + [mainPart]).bytes)?.type == expected)
        #expect(FileType.detect(in: ZipArchive([mainPart] + entries).bytes)?.type == expected)
        // The other entries alone are not evidence
        #expect(FileType.detect(in: ZipArchive(entries).bytes)?.type == .zip)
    }

    @Test("a table is a spreadsheet if the main part cannot be read")
    func iWorkDocumentWithDamage() {
        let mainPart = Self.mainPart([0x90, 0x4E])
        let table = ZipArchive.Entry("Index/Tables/Tile.iwa")
        for content in [
            ZipArchive.Entry("Index/Document.iwa", mainPart, isDeflated: true),
            ZipArchive.Entry("Index/Document.iwa", mainPart.dropLast()),
            ZipArchive.Entry("Index/Document.iwa"),
        ] {
            #expect(FileType.detect(in: ZipArchive([content, table]).bytes)?.type == .numbers)
        }
    }

    @Test(
        "names that are only similar are no evidence",
        arguments: [
            "Mimetype", "a/mimetype", "meta-inf/MANIFEST.MF", "classesa.dex", "classes.dex.txt",
            "lib/classes.dex", "3D/box.png", "a/3D/box.model",
        ]
    )
    func otherNames(name: String) {
        let archive = section(ZipArchive([.init(name, "application/epub+zip")]))
        #expect(Zip.kinds(in: archive) == .success([]))
    }

    @Test("a text that cannot be read is no evidence, and the other entries still count")
    func damagedTexts() throws {
        let manifest = ZipArchive.Entry("META-INF/MANIFEST.MF")
        let epub = ZipArchive([.init("mimetype", "application/epub+zip"), manifest]).bytes
        #expect(FileType.detect(in: epub)?.type == .epub)
        let directory = try #require(epub.firstRange(of: [0x50, 0x4B, 0x01, 0x02]))
        // An unknown compression method, a wrong size and a wrong offset
        for (field, value) in [(10, 99), (20, 0xFF), (42, 1)] as [(Int, UInt8)] {
            var damaged = epub
            damaged[directory.lowerBound + field] = value
            #expect(FileType.detect(in: damaged)?.type == .jar, "field \(field)")
        }
    }

    @Test("a text has at most 1 MB", arguments: [false, true])
    func textLimit(isDeflated: Bool) {
        let archive = { (size: Int) in
            let type = "application/epub+zip"
            let text = type + String(repeating: " ", count: size - type.utf8.count)
            return ZipArchive([
                .init("mimetype", text, isDeflated: isDeflated), .init("META-INF/MANIFEST.MF"),
            ])
        }
        // The deflated form has a few bytes for each block, and they count too
        let limit = 1_048_576 - (isDeflated ? 100 : 0)
        #expect(FileType.detect(in: archive(limit).bytes)?.type == .epub)
        #expect(FileType.detect(in: archive(1_048_577).bytes)?.type == .jar)
    }

    // MARK: The decision

    /// Returns the list of the parts of an Office file, with the type of the main part.
    private static func contentTypes(_ mainPart: String) -> ZipArchive.Entry {
        .init("[Content_Types].xml", "<Types><Override ContentType=\"\(mainPart)\"/></Types>")
    }

    @Test(
        "an archive with several kinds has the type of the most exact one",
        arguments: [
            (["META-INF/mozilla.rsa", "META-INF/MANIFEST.MF"], "application/epub+zip", .xpi),
            (["AndroidManifest.xml", "META-INF/MANIFEST.MF"], "application/epub+zip", .epub),
            (["AndroidManifest.xml", "META-INF/MANIFEST.MF"], "text/plain", .apk),
            (["META-INF/MANIFEST.MF", "3D/box.model"], "text/plain", .jar),
            (["3D/box.model", "Index/Document.iwa"], "text/plain", .threemf),
            (["Index/Document.iwa"], "text/plain", .pages),
            (["a.txt"], "text/plain", .zip),
        ] as [([String], String, FileTypeExtension)]
    )
    func decision(names: [String], mimeType: String, expected: FileTypeExtension) {
        let entries = names.map { ZipArchive.Entry($0) } + [.init("mimetype", mimeType)]
        for entries in [entries, entries.reversed()] {
            #expect(FileType.detect(in: ZipArchive(entries).bytes)?.type == expected)
        }
    }

    @Test(
        "a Visio template or stencil has the type of a drawing, but not if it has macros",
        arguments: ["drawing", "template", "stencil"]
    )
    func visioFiles(form: String) {
        let type = { (mainPart: String) in
            FileType.detect(in: ZipArchive([Self.contentTypes(mainPart)]).bytes)?.type
        }
        #expect(type("application/vnd.ms-visio.\(form).main+xml") == .vsdx)
        #expect(type("application/vnd.ms-visio.\(form).macroEnabled.main+xml") == .zip)
    }

    @Test("the type of the main part of a 3MF model is more exact than the other entries")
    func mainPartOfAModel() {
        let types = Self.contentTypes("application/vnd.ms-package.3dmanufacturing-3dmodel+xml")
        let archive = ZipArchive([.init("AndroidManifest.xml"), types])
        #expect(FileType.detect(in: archive.bytes)?.type == .threemf)
    }

    @Test(
        "the type of the main part can have single or double quotes",
        arguments: [
            ("application/vnd.openxmlformats-officedocument.wordprocessingml.document.main", .docx),
            ("application/vnd.ms-package.3dmanufacturing-3dmodel", .threemf),
        ] as [(String, FileTypeExtension)]
    )
    func quotes(mainPart: String, expected: FileTypeExtension) {
        for (quote, otherQuote) in [("\"", "\""), ("'", "'"), ("'", "\""), ("\"", "'")] {
            // The other part also has quotes, and its type does not count
            let other = "<Override ContentType=\(otherQuote)application/x.a+xml\(otherQuote)/>"
            let types = "\(other)<Override ContentType=\(quote)\(mainPart)+xml\(quote)/>\(other)"
            let archive = ZipArchive([.init("[Content_Types].xml", types)])
            #expect(FileType.detect(in: archive.bytes)?.type == expected, "\(quote)")
        }
    }

    @Test("the MIME type inside a document gives its type")
    func documentTypes() {
        for document in FileTypeDefinition.zipDocuments {
            for case .mimeType(let name) in document.alternatives {
                for form in [String(name), name.uppercased()] {
                    let archive = ZipArchive([.init("mimetype", form)])
                    #expect(FileType.detect(in: archive.bytes) == document.type, "\(form)")
                }
            }
        }
    }

    // MARK: The cost

    @Test("the size of an archive does not change what a detection reads")
    func cost() {
        let archive = { (size: Int) in
            ZipArchive([
                .init("photos.bin", Data(count: size)), .init("mimetype", "application/epub+zip"),
            ])
        }
        for size in [0, 10_000_000] {
            let file = section(archive(size), limit: 1_024 + 10 * ByteReader.minimumCost)
            #expect(
                FileTypeDefinition.all.type(of: file, isComplete: false).map(\.?.type)
                    == .success(.epub)
            )
        }
    }

    @Test("a thousand entries with the same name cost as much as one")
    func repeatedEntries() {
        let text = ZipArchive.Entry("mimetype", Data(count: 100_000), isDeflated: true)
        let archive = section(
            ZipArchive(Array(repeating: text, count: 1_000)),
            limit: 1_000 * 2 * ByteReader.minimumCost + 110_000
        )
        #expect(
            FileTypeDefinition.all.type(of: archive, isComplete: false).map(\.?.type)
                == .success(.zip)
        )
    }
}
