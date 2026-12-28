extension String {
    /// Creates a string from UTF-8 bytes. Invalid bytes become replacement characters.
    init(repairing bytes: RawSpan) {
        self = bytes.withUnsafeBytes { String(decoding: $0, as: UTF8.self) }
    }
}
