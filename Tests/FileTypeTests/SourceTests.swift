import Foundation
import Testing

@testable import FileType

/// The same bytes have the same type, no matter where FileType reads them.
@Suite("Every source gives the same type")
struct SourceTests {
    /// The fixtures whose type is lost when they are read from a file.
    ///
    /// FileType reads only the first 1,024 bytes of these files. The part that decides the type
    /// comes later: after a long ID3 header, or after a long chunk of a PNG.
    private static let lostInFiles: Set = [
        "fixture-id3v2.aac",
        "fixture-id3v2.flac",
        "fixture-itxt.png",
    ]

    @Test("finds all fixtures")
    func findsAllFixtures() {
        #expect(Fixtures.names.count > 280)
        #expect(Self.lostInFiles.isSubset(of: Fixtures.names))
    }

    @Test(
        "a fixture has one type in data, at a URL and in a file handle", arguments: Fixtures.names)
    func fixtureHasOneType(name: String) throws {
        try expectSameType(
            inFileAt: Fixtures.url(named: name),
            as: FileType.detect(in: try Fixtures.data(named: name)),
            isLost: Self.lostInFiles.contains(name))
    }

    @Test("a file has one type if a part after byte 1,024 decides it", arguments: LateFile.all)
    func lateFileHasOneType(file: LateFile) throws {
        let found = FileType.detect(in: file.bytes)
        #expect(found?.type == file.type)

        try withTemporaryFile(file.bytes) { url in
            try expectSameType(inFileAt: url, as: found, isLost: file.isLostInFiles)
        }
    }

    #if os(macOS) || os(Linux)
    @Test("a slice of data has the type of its bytes")
    func sliceHasTheTypeOfItsBytes() async {
        // The crash ends the process, so the body runs in a process of its own
        await withKnownIssue("FileType uses offsets as the indices of the data") {
            await #expect(processExitsWith: .success) {
                for name in Fixtures.names {
                    let data = try Fixtures.data(named: name)
                    let slice = (Data(count: 3) + data).dropFirst(3)
                    #expect(FileType.detect(in: slice) == FileType.detect(in: data), "\(name)")
                }
            }
        }
    }
    #endif

    /// Expects a type at a URL and in a file handle. If the type is lost there, each of the two is
    /// a known issue of its own, so a fix of only one of them is visible.
    private func expectSameType(
        inFileAt url: URL, as expected: FileType?, isLost: Bool,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let fileHandle = try FileHandle(forReadingFrom: url)
        defer { try? fileHandle.close() }

        // An error here is not the known issue, so the files are read outside of it
        let found = [
            ("a URL", try FileType.detect(contentsOf: url)),
            ("a file handle", try FileType.detect(using: fileHandle)),
        ]
        for (source, type) in found {
            withKnownIssue(
                "FileType reads only the first 1,024 bytes of a file",
                sourceLocation: sourceLocation
            ) {
                #expect(type == expected, "from \(source)", sourceLocation: sourceLocation)
            } when: {
                isLost
            }
        }
    }

    private func withTemporaryFile(_ bytes: Data, _ body: (URL) throws -> Void) throws {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "filetype-tests-\(UUID().uuidString)")
        try bytes.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        try body(url)
    }
}
