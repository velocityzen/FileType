import Bytes

/// A file format that several file types share.
///
/// The files of such a format start with the same bytes. A value of the format is one kind of its
/// files, for example a Matroska file with audio. A definition gives each kind a file type:
///
/// ```swift
/// FileTypeDefinition(Matroska.self) {
///     Kind(.video, .other) { FileType(type: .mkv, ext: "mkv", mime: "video/x-matroska") }
///     Kind(.audio) { FileType(type: .mka, ext: "mka", mime: "audio/x-matroska") }
/// }
/// ```
///
/// The format does not know the file types, and the definition does not know how to read the file.
protocol FileFormat: Hashable, Sendable {
    /// The result of ``kinds(in:)``: `Self?` if a file has at most one kind, or `Set<Self>` if it
    /// can have several.
    associatedtype Kinds: FoundKinds<Self>

    /// The condition that the first bytes of each file in this format meet.
    static var signature: Signature { get }
    /// The part of a file that ``kinds(in:)`` reads.
    static var reads: FileTypeDataRequirement { get }

    /// Returns the kinds of a file.
    ///
    /// A file can have several kinds. For example, a video usually also has audio. The definition
    /// decides which of them is the most important.
    ///
    /// This function can use offsets from the file without a test. A read outside the file fails
    /// with ``ByteReaderError/damaged``, and then the definition does not match.
    ///
    /// - Parameter file: The file to read. Its first bytes match the signature.
    /// - Returns: The kinds, or nothing if the function does not know them. A kind can also have no
    ///   file type in the definition.
    static func kinds(in file: ByteSection) -> Result<Kinds, ByteReaderError>
}

/// The kinds that a format finds in a file.
///
/// An optional is one kind or none. It needs no memory on the heap, and a set does.
protocol FoundKinds<Format> {
    associatedtype Format

    /// Returns the lowest position of the kinds, or `nil` if no kind has a position.
    ///
    /// - Parameter position: A closure that returns the position of a kind in a definition.
    func lowestPosition(_ position: (Format) -> Int?) -> Int?
}

extension Optional: FoundKinds where Wrapped: FileFormat {
    func lowestPosition(_ position: (Wrapped) -> Int?) -> Int? {
        flatMap(position)
    }
}

extension Set: FoundKinds where Element: FileFormat {
    func lowestPosition(_ position: (Element) -> Int?) -> Int? {
        // The test saves a retain for each archive that is only an archive
        isEmpty ? nil : lazy.compactMap(position).min()
    }
}

/// A line in the definition of a ``FileFormat``: some kinds of files, and their file type.
struct Kind<Format: FileFormat>: Sendable {
    /// The kinds that have the file type. A file needs only one of them.
    let alternatives: [Format]
    /// The file type.
    let type: FileType

    /// Creates a line for one or more kinds.
    ///
    /// - Parameters:
    ///   - alternatives: The kinds. A file needs only one of them.
    ///   - type: The file type of these files.
    init(_ alternatives: Format..., type: () -> FileType) {
        self.init(alternatives: alternatives, type: type())
    }

    init(alternatives: [Format], type: FileType) {
        self.alternatives = alternatives
        self.type = type
    }
}
