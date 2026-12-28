import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

/// The same bytes have the same type, no matter where FileType reads them.
@Suite("Every source gives the same type")
struct SourceTests {
    @Test("finds all fixtures")
    func findsAllFixtures() {
        #expect(Fixtures.names.count > 280)
    }

    @Test(
        "a fixture has one type in data, at a URL, in a file handle and in a reader",
        arguments: Fixtures.names
    )
    func fixtureHasOneType(name: String) throws {
        try expectSameType(
            inFileAt: Fixtures.url(named: name),
            as: FileType.detect(in: try Fixtures.data(named: name))
        )
    }

    @Test("a file has one type if a part after byte 1,024 decides it", arguments: LateFile.all)
    func lateFileHasOneType(file: LateFile) throws {
        let found = FileType.detect(in: file.bytes)
        #expect(found?.type == file.type)

        try withTemporaryFile(file.bytes) { url in
            try expectSameType(inFileAt: url, as: found)
        }
    }

    @Test("a slice of data has the type of its bytes", arguments: Fixtures.names)
    func sliceHasTheTypeOfItsBytes(name: String) throws {
        let data = try Fixtures.data(named: name)
        let slice = (Data(count: 3) + data).dropFirst(3)
        #expect(FileType.detect(in: slice) == FileType.detect(in: data))
    }

    /// Expects a type at a URL, in a file handle and in a reader.
    private func expectSameType(
        inFileAt url: URL,
        as expected: FileType?,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let fileHandle = try FileHandle(forReadingFrom: url)
        defer { try? fileHandle.close() }

        let atURL = try FileType.read(from: url).get()
        #expect(atURL == expected, "at a URL", sourceLocation: sourceLocation)
        let inFileHandle = try FileType.read(from: fileHandle).get()
        #expect(inFileHandle == expected, "in a file handle", sourceLocation: sourceLocation)
        let withFile = ByteReader.file(at: url)
        let inReader = try withFile { FileType.read(from: $0) }.get()
        #expect(inReader == expected, "in a reader", sourceLocation: sourceLocation)
    }
}
