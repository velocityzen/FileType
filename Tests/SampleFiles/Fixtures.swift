import Foundation

/// The sample files in `Tests/Fixtures`.
///
/// Each client of the package downloads these files, so they must be small. The samples for MTS, CR2,
/// FLIF and GLB, and `fixture.sub.mpg`, have only the first 128 KB of the original file. Do not
/// shorten ZIP archives, PDF files or disk images, because the library also reads their end.
package enum Fixtures {
    /// The folder that contains the sample files.
    package static let directory =
        URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Fixtures", directoryHint: .isDirectory)

    /// The names of all sample files, in alphabetical order.
    package static let names: [String] =
        ((try? FileManager.default.contentsOfDirectory(
            atPath: directory.path(percentEncoded: false)
        )) ?? [])
        .filter { $0.hasPrefix("fixture") }
        .sorted()

    /// Returns the URL of a sample file, which does not need to exist.
    package static func url(named name: String) -> URL {
        directory.appending(path: name, directoryHint: .notDirectory)
    }

    /// Returns a Boolean value that indicates whether a sample file exists.
    package static func exists(named name: String) -> Bool {
        FileManager.default.fileExists(atPath: url(named: name).path(percentEncoded: false))
    }

    /// Returns the bytes of a sample file.
    package static func data(named name: String) throws -> Data {
        try Data(contentsOf: url(named: name), options: .mappedIfSafe)
    }
}
