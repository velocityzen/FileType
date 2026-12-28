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

    @Test("a closed file handle is an error and does not stop the process")
    func closedFileHandle() throws {
        let fileHandle = try FileHandle(forReadingFrom: image)
        try fileHandle.close()
        let error = FileTypeReadError(reason: "the file handle is not open", code: .EBADF)
        #expect(FileType.read(from: fileHandle) == .failure(error))
        #expect(FileType.read(from: fileHandle, matching: [.image]) == .failure(error))
    }

    @Test("the handle of a descriptor that is not open is an error")
    func unknownDescriptor() {
        // The system permits far fewer open files
        let fileHandle = FileHandle(fileDescriptor: .max, closeOnDealloc: false)
        #expect(
            FileType.read(from: fileHandle)
                == .failure(FileTypeReadError(reason: "the file handle is not open", code: .EBADF))
        )
    }

    @Test("a closed pipe is an error and does not stop the process")
    func closedPipe() throws {
        let fileHandle = Pipe().fileHandleForReading
        try fileHandle.close()
        #expect(throws: FileTypeReadError.self) { try FileType.read(from: fileHandle).get() }
    }

    @Test("the description of an error can follow the path of the file")
    func descriptionOfAnError() {
        let error = FileTypeReadError(reason: "permission denied", code: .EACCES)
        #expect("photo.jpg: \(error)" == "photo.jpg: it could not be read: permission denied")
        #expect(error.localizedDescription == error.description)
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
