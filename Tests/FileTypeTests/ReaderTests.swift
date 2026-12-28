import Bytes
import Foundation
import SampleFiles
import Synchronization
import Testing

@testable import FileType

/// Tests for a reader that the search shares with other code.
@Suite("Readers")
struct ReaderTests {
    /// The offsets of the parts that a reader loads from its source.
    private final class Loads: Sendable {
        private let offsets = Mutex<[Int]>([])

        var all: [Int] { offsets.withLock { $0 } }

        func append(_ offset: Int) {
            offsets.withLock { $0.append(offset) }
        }
    }

    /// Returns a reader that loads 4 KB at a time, like the reader of a file.
    private func reader(of bytes: Data, limit: Int = .max, loads: Loads = Loads()) -> ByteReader {
        ByteReader(size: bytes.count, limit: limit, windowSize: 4_096) { span, offset in
            loads.append(offset)
            for byte in bytes.dropFirst(offset).prefix(span.freeCapacity) {
                span.append(byte)
            }
            return .success(())
        }
    }

    @Test("the start of the file is loaded once for the type and for a parser")
    func startIsLoadedOnce() throws {
        let photo = try Fixtures.data(named: "fixture.jpg")
        let loads = Loads()
        let reader = reader(of: photo, loads: loads)

        #expect(try FileType.read(from: reader).get()?.type == .jpg)
        #expect(loads.all == [0])
        let start = [UInt8](photo.prefix(64))
        #expect(reader.read(at: 0, count: 64) == .success(start))
        #expect(reader.limited(to: 1_000).read(at: 0, count: 64) == .success(start))
        #expect(loads.all == [0])
    }

    @Test("a parser can use the reader in the closure that opened the file")
    func parserInTheSameClosure() throws {
        let withFile = ByteReader.file(at: Fixtures.url(named: "fixture.png"))
        let width = withFile { reader in
            FileType.read(from: reader).flatMap { fileType in
                fileType?.type == .png
                    ? ByteSection(reader.limited(to: 1_000))
                        .integer(UInt32.self, at: 16, order: .bigEndian).map(Optional.some)
                    : .success(nil)
            }
        }
        #expect(try #require(try width.get()) > 0)
    }

    @Test("the search counts against the limit of the reader, and not against a new limit")
    func limit() throws {
        let photo = try Fixtures.data(named: "fixture.jpg")
        let reader = reader(of: photo, limit: 1_000)
        #expect(try FileType.read(from: reader).get()?.type == .jpg)
        #expect(reader.read(at: 0, count: 900) == .failure(.readLimitExceeded))
        #expect(throws: Never.self) { try reader.limited(to: 1_000).read(at: 0, count: 900).get() }
    }

    @Test("a reader whose limit is used up is an error, and not an unknown type")
    func usedUpLimit() throws {
        let photo = try Fixtures.data(named: "fixture.jpg")
        #expect(
            FileType.read(from: reader(of: photo, limit: 0)) == .failure(.readLimitExceeded)
        )
    }

    @Test("the error of the source is the result")
    func errorOfTheSource() {
        let error = ByteReaderError.unreadable("the network is down", code: .ENETDOWN)
        let reader = ByteReader(size: 1_000) { _, _ in .failure(error) }
        #expect(FileType.read(from: reader) == .failure(error))
    }

    @Test("a reader of a closed file is an error")
    func closedFile() throws {
        let withFile = ByteReader.file(at: Fixtures.url(named: "fixture.jpg"))
        let reader = try withFile { .success($0) }.get()
        #expect(throws: ByteReaderError.self) { try FileType.read(from: reader).get() }
    }
}
