import Bytes
import Foundation
import Testing

@testable import FileType

/// A format for the tests. After the signature, each byte is the code of a kind.
private enum Letters: UInt8, FileFormat, CaseIterable {
    case a = 0x61
    case b = 0x62
    case c = 0x63

    static let signature: Signature = "*"
    static let reads = FileTypeDataRequirement.prefix(3)

    static func kinds(in file: ByteSection) -> Result<Set<Letters>, ByteReaderError> {
        file.read(at: 1, count: 2).map { Set($0.compactMap(Letters.init(rawValue:))) }
    }
}

/// A format with at most one kind for each file, and without a fixed list of kinds.
///
/// The kind is the first byte after the signature. A space is no kind.
private struct FirstLetter: FileFormat {
    let code: UInt8

    static let signature: Signature = "*"
    static let reads = FileTypeDataRequirement.fullFile

    static func kinds(in file: ByteSection) -> Result<FirstLetter?, ByteReaderError> {
        file.integer(UInt8.self, at: 1, order: .bigEndian)
            .map { $0 == 0x20 ? nil : FirstLetter(code: $0) }
    }
}

@Suite("Formats that several types share")
struct FileFormatTests {
    private static let gif = FileType(type: .gif, ext: "gif", mime: "image/gif")
    private static let png = FileType(type: .png, ext: "png", mime: "image/png")

    private func type(
        of text: String,
        _ definition: FileTypeDefinition
    ) -> Result<FileType?, ByteReaderError> {
        definition.type(of: ByteSection(ByteReader(Data(text.utf8))))
    }

    @Test(
        "if a file has several kinds, the first line decides",
        arguments: [
            ("*ab", gif), ("*ba", gif), ("*bc", gif), ("*b ", gif), ("*a ", png), ("*c ", png),
            ("*ca", png), ("*  ", nil), ("*xy", nil),
            // The file ends too early
            ("*b", nil),
        ] as [(String, FileType?)]
    )
    func firstLine(text: String, expected: FileType?) {
        let definition = FileTypeDefinition(Letters.self) {
            Kind(.b) { Self.gif }
            Kind(.a, .c) { Self.png }
        }
        #expect(type(of: text, definition) == .success(expected))
        #expect(definition.types == [Self.gif, Self.png])
        #expect(definition.requirement == .prefix(3))
    }

    @Test(
        "a kind without a line has no type",
        arguments: [("*a", gif), ("*b", nil), ("* ", nil), ("*", nil)] as [(String, FileType?)]
    )
    func otherKind(text: String, expected: FileType?) {
        let definition = FileTypeDefinition(FirstLetter.self) {
            Kind(FirstLetter(code: 0x61)) { Self.gif }
        }
        #expect(type(of: text, definition) == .success(expected))
        #expect(definition.requirement == .fullFile)
    }

    // The library makes this test only in a debug build, and not every system can start a process
    #if DEBUG && (os(macOS) || os(Linux))
        @Test("a fixed list of kinds must be complete")
        func incompleteList() async {
            await #expect(processExitsWith: .failure) {
                _ = FileTypeDefinition(Letters.self) {
                    Kind(.a, .b) { FileType(type: .gif, ext: "gif", mime: "image/gif") }
                }
            }
        }
    #endif
}
