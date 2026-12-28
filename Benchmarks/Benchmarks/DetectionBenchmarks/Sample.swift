import FileType
import Foundation

/// A sample file from `Tests/Fixtures`, and the type that FileType detects.
struct Sample: Sendable {
    /// The name of the format in the results.
    let format: String
    /// The type of the file, or `nil` if FileType does not know it.
    let type: FileTypeExtension?
    let url: URL

    init(_ format: String, fixture name: String, type: FileTypeExtension?) {
        self.format = format
        self.type = type
        self.url = Self.fixtureURL(named: name)
    }

    /// Returns the URL of a file in `Tests/Fixtures`.
    static func fixtureURL(named name: String) -> URL {
        URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../Tests/Fixtures/\(name)")
            .standardizedFileURL
    }

    /// Returns the bytes of the file, and makes sure that FileType detects the expected type.
    ///
    /// A different type comes from a different definition, so the benchmark then measures something
    /// else.
    func data() throws -> Data {
        let data = try Data(contentsOf: url)
        let found = FileType.detect(in: data)?.type
        precondition(found == type, "\(url.lastPathComponent) is \(String(describing: found))")
        return data
    }
}

extension Sample {
    /// One file for each path through the definitions.
    static let all = [
        // A definition near the start of the list matches
        Sample("JPEG", fixture: "fixture.jpg", type: .jpg),
        // A check reads the chunks one after another
        Sample("PNG", fixture: "fixture.png", type: .png),
        // The entries of the archive decide the type
        Sample("DOCX", fixture: "fixture.docx", type: .docx),
        // A check searches the whole file for the data of Illustrator
        Sample("PDF", fixture: "fixture.pdf", type: .pdf),
        // A check first decodes the file as text, because it can be a streaming manifest
        Sample("XML", fixture: "fixture.xml", type: .xml),
        // A definition near the end of the list matches
        Sample("MP3", fixture: "fixture.mp3", type: .mp3),
        // No definition matches
        Sample("unknown", fixture: "fixture.unicorn", type: nil),
    ]
}
