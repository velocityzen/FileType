import Foundation

/// Runs a test with a file that has these bytes, and removes the file when the test ends.
package func withTemporaryFile<Value>(
    _ bytes: Data,
    _ body: (URL) throws -> Value
) throws -> Value {
    let url = URL.temporaryDirectory.appending(path: "filetype-tests-\(UUID().uuidString)")
    try bytes.write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    return try body(url)
}
