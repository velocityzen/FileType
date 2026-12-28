import Bytes

/// A description of a file type: its file extension, its MIME type and how to recognize it.
///
/// A definition recognizes a file in one step or in two:
///
/// 1. The ``signature`` looks at the first bytes of the file. For most types, this is enough.
/// 2. A ``Check`` reads more of the file. Such a definition can find several types that start with
///    the same bytes. For example, a ZIP archive can be a Word document or an Android app.
///
/// To add a file type, add a case to ``FileTypeExtension``. Then add a definition to one of the
/// lists in this folder, such as ``images``:
///
/// ```swift
/// FileTypeDefinition(.gif, ext: "gif", mime: "image/gif") { "GIF" }
/// ```
///
/// The first definition that matches a file decides its type, so the order is important. See
/// ``all``.
struct FileTypeDefinition: Sendable {
    /// The file types that the definition can find.
    let types: [FileType]
    /// The condition that the first bytes of a file must meet.
    let signature: Signature
    /// The step that decides the type of a file with the signature.
    private let decision: Decision

    /// A way to decide the type of a file with the signature.
    private enum Decision {
        /// The signature is enough. The definition has only one type.
        case signature
        /// A check reads more of the file and picks one of the types.
        case check(reads: FileTypeDataRequirement, Check)
    }

    /// A function that reads a file and returns its type, or `nil` if it does not recognize it.
    ///
    /// A check can use offsets from the file without a test. A read outside the file fails with
    /// ``ByteReaderError/damaged``, and then the definition does not match.
    typealias Check = @Sendable (ByteSection) -> Result<FileTypeExtension?, ByteReaderError>

    /// Creates a definition for a type that the signature alone identifies.
    ///
    /// - Parameters:
    ///   - type: The type to define.
    ///   - ext: The usual file extension, without a dot.
    ///   - mime: The MIME type.
    ///   - signature: The parts of the signature. A file must have all of them.
    init(
        _ type: FileTypeExtension,
        ext: String,
        mime: String,
        @ArrayBuilder<Signature> signature: () -> [Signature]
    ) {
        self.init(FileType(type: type, ext: ext, mime: mime), signature: signature)
    }

    /// Creates a definition for an existing file type.
    ///
    /// Use this initializer if several definitions share one file type.
    ///
    /// - Parameters:
    ///   - type: The file type to define.
    ///   - signature: The parts of the signature. A file must have all of them.
    init(_ type: FileType, @ArrayBuilder<Signature> signature: () -> [Signature]) {
        self.init(types: [type], parts: signature(), decision: .signature)
    }

    /// Creates a definition for types that the signature alone cannot identify.
    ///
    /// - Parameters:
    ///   - requirement: The part of the file that the check reads.
    ///   - check: A function that reads the file and returns one of the types.
    ///   - signature: The parts of the signature. A file must have all of them.
    ///   - types: The types that the check can return. Each ``FileTypeExtension`` can occur only
    ///     once.
    init(
        reads requirement: FileTypeDataRequirement,
        check: @escaping Check,
        @ArrayBuilder<Signature> signature: () -> [Signature],
        @ArrayBuilder<FileType> types: () -> [FileType]
    ) {
        self.init(
            types: types(),
            parts: signature(),
            decision: .check(reads: requirement, check)
        )
    }

    private init(types: [FileType], parts: [Signature], decision: Decision) {
        let onlyPart = parts.count == 1 ? parts.first : nil
        self.init(types: types, signature: onlyPart ?? .all(parts), decision: decision)
    }

    private init(types: [FileType], signature: Signature, decision: Decision) {
        self.types = types
        self.signature = signature
        self.decision = decision
    }
}

extension FileTypeDefinition {
    /// The number of bytes at the start of a file that can rule out the definition.
    var minimumPrefixLength: Int {
        switch requirement {
            case .prefix(let count): count
            case .fullFile: signature.length
        }
    }

    /// The part of a file that the definition needs to find a type.
    var requirement: FileTypeDataRequirement {
        switch decision {
            case .check(reads: .fullFile, _): .fullFile
            case .check(reads: .prefix(let count), _): .prefix(max(count, signature.length))
            case .signature: .prefix(signature.length)
        }
    }

    /// Returns the type of a file that has the signature of the definition.
    ///
    /// A file can have the correct signature and be damaged after it. The result is then `nil`, so
    /// that a later definition can still find a more general type.
    ///
    /// - Parameter file: The file to read. Its first bytes must match the signature.
    /// - Returns: The type, or `nil` if the check does not recognize the file. The result is a
    ///   failure only if the system cannot read the file.
    func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
        switch decision {
            case .signature: .success(types.first)
            case .check(_, let check):
                check(file)
                    .map { found in types.first { $0.type == found } }
                    .ignoringDamage()
        }
    }
}

extension [FileTypeDefinition] {
    /// Returns the type of a file, from the first definition that matches.
    ///
    /// Any audio file can start with an ID3 header. The text or the image in this header can look
    /// like the signature of another type, so this function skips the header.
    ///
    /// - Parameters:
    ///   - file: The file to read.
    ///   - isComplete: A Boolean value that indicates whether these are all bytes of the file.
    /// - Returns: The type, or `nil` if no definition matches. The result is a failure only if the
    ///   system cannot read the file.
    func type(of file: ByteSection, isComplete: Bool) -> Result<FileType?, ByteReaderError> {
        file.searchAfterID3Headers(
            length: FileTypeDefinition.longestSignatureLength,
            isComplete: isComplete
        ) { content, start, place in
            type(ofContent: content, start: start, place: place)
        }
    }

    /// Returns the type of the content after the ID3 headers of a file.
    ///
    /// - Parameters:
    ///   - content: The content, which is the whole file if there are no ID3 headers.
    ///   - start: The first bytes of the content.
    ///   - place: The place where the content starts. After a header, MP3 audio can also start late.
    ///     If the file ends inside a header, its type is MP3, because most files with such a header
    ///     are MP3 files. The image in the header can look like any type, so it does not count.
    func type(
        ofContent content: ByteSection,
        start: RawSpan,
        place: ID3ContentPlace
    ) -> Result<FileType?, ByteReaderError> {
        switch place {
            case .start: firstMatch(in: content, start: start)
            case .afterHeader:
                firstMatch(in: content, start: start).flatMap { match in
                    match.map { .success($0) }
                        ?? hasLateMP3Audio(content)
                        .map { $0 ? FileTypeDefinition.mp3 : nil }
                        .ignoringDamage()
                }
            case .insideHeader: .success(FileTypeDefinition.mp3)
        }
    }

    /// Returns the type from the first definition that matches the start of a file.
    private func firstMatch(
        in file: ByteSection,
        start: RawSpan
    ) -> Result<FileType?, ByteReaderError> {
        // This is a loop because a closure cannot capture the span. It uses positions, because a
        // loop over the definitions retains and releases each one.
        for position in indices where self[position].signature.matches(start) {
            switch self[position].type(of: file) {
                case .success(nil): continue
                case let result: return result
            }
        }
        return .success(nil)
    }
}
