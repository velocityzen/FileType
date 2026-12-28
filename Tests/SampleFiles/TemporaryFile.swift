import Foundation

/// Calls a closure with the URL of a temporary file, and then removes the file.
///
/// - Parameters:
///   - bytes: The content of the file.
///   - body: A closure that uses the file.
/// - Returns: The value that the closure returns.
package func withTemporaryFile<Value>(
    _ bytes: Data,
    _ body: (URL) throws -> Value
) throws -> Value {
    let url = URL.temporaryDirectory.appending(path: "filetype-tests-\(UUID().uuidString)")
    try bytes.write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    return try body(url)
}
