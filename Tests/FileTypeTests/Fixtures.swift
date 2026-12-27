import Foundation

/// The files in `Tests/Fixtures`.
enum Fixtures {
    static let directory =
        URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appending(path: "Fixtures", directoryHint: .isDirectory)

    /// The names of all fixtures, in alphabetical order.
    static let names: [String] =
        ((try? FileManager.default.contentsOfDirectory(
            atPath: directory.path(percentEncoded: false))) ?? [])
        .filter { $0.hasPrefix("fixture") }
        .sorted()

    static func url(named name: String) -> URL {
        directory.appending(path: name, directoryHint: .notDirectory)
    }

    static func exists(named name: String) -> Bool {
        FileManager.default.fileExists(atPath: url(named: name).path(percentEncoded: false))
    }

    static func data(named name: String) throws -> Data {
        try Data(contentsOf: url(named: name), options: .mappedIfSafe)
    }
}
