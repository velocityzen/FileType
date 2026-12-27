extension String {
    /// Creates a string from bytes in UTF-8. A replacement character takes the place of bytes that
    /// are not valid.
    init(repairing bytes: RawSpan) {
        self = bytes.withUnsafeBytes { String(decoding: $0, as: UTF8.self) }
    }
}
