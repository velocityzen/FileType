import Bytes

/// A test for a file type that the signature alone cannot identify.
///
/// The extensions of this type contain the checks. A definition uses one of them together with its
/// signature:
///
/// ```swift
/// FileTypeDefinition(.asar, ext: "asar", mime: "application/x-asar", check: .asarHeader) {
///     [0x04, 0x00, 0x00, 0x00]
/// }
/// ```
struct Check: Sendable {
    /// The part of a file that the check reads.
    let reads: FileTypeDataRequirement
    /// Returns a Boolean value that indicates whether a file has the type.
    ///
    /// This function can use offsets from the file without a test. A read outside the file fails
    /// with ``ByteReaderError/damaged``, and then the definition does not match.
    let matches: @Sendable (ByteSection) -> Result<Bool, ByteReaderError>
}
