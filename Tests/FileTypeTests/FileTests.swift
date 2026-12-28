import Bytes
import Foundation
import SampleFiles
import Testing

@testable import FileType

@Suite("Files")
struct FileTests {
    private let image = Fixtures.url(named: "fixture.jpg")

    @Test("a search in some groups finds only their types")
    func groups() throws {
        let fileHandle = try FileHandle(forReadingFrom: image)
        defer { try? fileHandle.close() }

        for (groups, expected) in [
            (nil, .jpg), ([.image], .jpg), ([.audio, .image], .jpg), ([.audio, .video], nil),
            ([], nil),
        ] as [([FileTypeMIMEGroup]?, FileTypeExtension?)] {
            #expect(try FileType.read(from: image, matching: groups).get()?.type == expected)
            #expect(try FileType.read(from: fileHandle, matching: groups).get()?.type == expected)
            let reader = ByteReader(try Data(contentsOf: image))
            #expect(try FileType.read(from: reader, matching: groups).get()?.type == expected)
        }
    }

    @Test("a photo is not a video")
    func photoInTheGroupOfVideos() {
        let photo = Fixtures.url(named: "fixture-heic.heic")
        #expect(FileType.read(from: photo, matching: [.audio, .video]) == .success(nil))
    }

    @Test("a file handle keeps its offset, and the detection starts at the start of the file")
    func offsetOfAHandle() throws {
        let fileHandle = try FileHandle(forReadingFrom: image)
        defer { try? fileHandle.close() }
        try fileHandle.seek(toOffset: 100)

        #expect(try FileType.read(from: fileHandle).get()?.type == .jpg)
        #expect(try fileHandle.offset() == 100)
    }

    @Test("an empty file has no known type")
    func emptyFile() throws {
        try withTemporaryFile(Data()) { url in
            #expect(FileType.read(from: url) == .success(nil))
        }
    }

    // MARK: Failures

    @Test("a file that is missing is an error")
    func missingFile() {
        let url = URL.temporaryDirectory.appending(path: "filetype-tests-\(UUID().uuidString)")
        #expect(
            FileType.read(from: url)
                == .failure(FileTypeReadError(reason: "no such file or directory", code: .ENOENT))
        )
    }

    @Test("a folder is an error")
    func folder() {
        #expect(
            FileType.read(from: Fixtures.directory)
                == .failure(FileTypeReadError(reason: "it is not a file"))
        )
    }

    // The user `root` can read each file
    @Test("a file without permission is an error", .enabled(if: geteuid() != 0))
    func fileWithoutPermission() throws {
        try withTemporaryFile(Data("GIF89a".utf8)) { url in
            try FileManager.default.setAttributes(
                [.posixPermissions: 0],
                ofItemAtPath: url.path(percentEncoded: false)
            )
            #expect(
                FileType.read(from: url)
                    == .failure(FileTypeReadError(reason: "permission denied", code: .EACCES))
            )
        }
    }

    @Test("the address of a page is an error, also if its path is the path of a file")
    func webAddress() throws {
        var address = URLComponents()
        address.scheme = "https"
        address.host = "example.com"
        address.path = image.path(percentEncoded: false)
        #expect(
            FileType.read(from: try #require(address.url))
                == .failure(FileTypeReadError(reason: "it is not the URL of a file"))
        )
    }

    @Test("a pipe is an error")
    func pipe() {
        #expect(
            FileType.read(from: Pipe().fileHandleForReading)
                == .failure(FileTypeReadError(reason: "it is not a file"))
        )
    }

    @Test("the handle of a folder is an error")
    func handleOfAFolder() {
        let descriptor = open(Fixtures.directory.path(percentEncoded: false), O_RDONLY)
        let fileHandle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        #expect(
            FileType.read(from: fileHandle)
                == .failure(FileTypeReadError(reason: "it is not a file"))
        )
    }

    private static let closedHandles: [@Sendable () throws -> FileHandle] = [
        { try FileHandle(forReadingFrom: Fixtures.url(named: "fixture.jpg")) },
        { Pipe().fileHandleForReading },
        // The system permits far fewer open files, so this descriptor is never open
        { FileHandle(fileDescriptor: .max, closeOnDealloc: false) },
    ]

    @Test(
        "a closed file handle is an error and does not stop the process",
        arguments: closedHandles.indices,
        [0, EPERM, ESPIPE, ENOENT]
    )
    func closedFileHandle(position: Int, earlierError: Int32) throws {
        let fileHandle = try Self.closedHandles[position]()
        try? fileHandle.close()
        // Foundation can give this code as the reason, although another call caused it
        errno = earlierError
        #expect(
            FileType.read(from: fileHandle)
                == .failure(FileTypeReadError(reason: "the file handle is not open", code: .EBADF))
        )
    }

    @Test("an error has a description for the path of the file, and a full sentence")
    func descriptionsOfAnError() {
        let error = FileTypeReadError(reason: "permission denied", code: .EACCES)
        #expect("photo.jpg: \(error)" == "photo.jpg: it could not be read: permission denied")
        #expect(error.localizedDescription == "The file could not be read: permission denied.")
    }

    // MARK: Deprecated functions

    @available(*, deprecated)
    @Test("the functions of version 2 give the same type, and throw the error")
    func functionsOfVersion2() throws {
        let fileHandle = try FileHandle(forReadingFrom: image)
        defer { try? fileHandle.close() }

        #expect(try FileType.detect(contentsOf: image)?.type == .jpg)
        #expect(try FileType.detect(contentsOf: image, matching: .image)?.type == .jpg)
        #expect(try FileType.detect(contentsOf: image, matching: [.audio]) == nil)
        #expect(try FileType.detect(using: fileHandle)?.type == .jpg)
        #expect(try FileType.detect(using: fileHandle, matching: .image)?.type == .jpg)
        #expect(try FileType.detect(using: fileHandle, matching: [.audio]) == nil)
        #expect(throws: FileTypeReadError(reason: "it is not a file")) {
            try FileType.detect(contentsOf: Fixtures.directory)
        }
    }
}
