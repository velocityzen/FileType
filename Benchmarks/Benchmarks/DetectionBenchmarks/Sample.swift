import FileType
import Foundation

/// A fixture of the tests, and the type that FileType gives it.
struct Sample: Sendable {
    /// The name of the format in the results.
    let format: String
    /// The type of the file, or `nil` if FileType does not know it.
    let type: FileTypeExtension?
    let url: URL

    init(_ format: String, _ name: String, _ type: FileTypeExtension?) {
        self.format = format
        self.type = type
        self.url = Self.fixture(name)
    }

    /// Returns the location of a fixture of the tests.
    static func fixture(_ name: String) -> URL {
        URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../Tests/Fixtures/\(name)")
            .standardizedFileURL
    }

    /// Reads the file, after it makes sure that FileType gives it the expected type.
    ///
    /// A detection with another result stops at another definition, so it measures something else.
    func data() throws -> Data {
        let data = try Data(contentsOf: url)
        let found = FileType.detect(in: data)?.type
        precondition(found == type, "\(url.lastPathComponent) is \(String(describing: found))")
        return data
    }
}

extension Sample {
    /// One file for each way through the definitions.
    static let all = [
        // A definition near the start of the list finds it
        Sample("JPEG", "fixture.jpg", .jpg),
        // A check reads its chunks one after another
        Sample("PNG", "fixture.png", .png),
        // The type comes from the entries of an archive
        Sample("DOCX", "fixture.docx", .docx),
        // The whole file is searched for the text of an Illustrator file
        Sample("PDF", "fixture.pdf", .pdf),
        // The file is decoded as text for the streaming manifests first
        Sample("XML", "fixture.xml", .xml),
        // The last definitions find it
        Sample("MP3", "fixture.mp3", .mp3),
        // No definition finds it
        Sample("unknown", "fixture.unicorn", nil),
    ]
}
