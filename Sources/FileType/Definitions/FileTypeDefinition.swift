import Bytes

/// A description of a file type: its file extension, its MIME type and how to recognize it.
///
/// A definition has one of three forms:
///
/// - A signature. For most types, the first bytes of the file are enough:
///
///   ```swift
///   FileTypeDefinition(.gif, ext: "gif", mime: "image/gif") { "GIF" }
///   ```
///
/// - A signature and a ``Check``, which reads more of the file. Use this form if files of other types
///   can have the same signature:
///
///   ```swift
///   FileTypeDefinition(.asar, ext: "asar", mime: "application/x-asar", check: .asarHeader) {
///       [0x04, 0x00, 0x00, 0x00]
///   }
///   ```
///
/// - A ``FileFormat`` that several types share. Each line gives some kinds of files their type. A
///   file can have several kinds, and then the first line decides:
///
///   ```swift
///   FileTypeDefinition(ASF.self) {
///       Kind(.video) { FileType(type: .wmv, ext: "wmv", mime: "video/x-ms-wmv") }
///       Kind(.audio) { FileType(type: .wma, ext: "wma", mime: "audio/x-ms-wma") }
///   }
///   ```
///
/// To add a file type, add a case to ``FileTypeExtension``. Then add a definition to one of the
/// lists in this folder, such as ``images``, or a line to the definition of its format.
///
/// The first definition that matches a file decides its type, so the order is important. See
/// ``all``.
struct FileTypeDefinition: Sendable {
    /// The file types that the definition can find. A type can occur more than once.
    let types: [FileType]
    /// The condition that the first bytes of a file must meet.
    let signature: Signature
    /// The step that decides the type of a file with the signature.
    private let decision: Decision

    /// A way to decide the type of a file with the signature.
    private enum Decision {
        /// The signature is enough. The definition has only one type.
        case signature
        /// A function reads more of the file and returns its type, or `nil` if the definition does
        /// not match.
        case content(
            reads: FileTypeDataRequirement,
            @Sendable (ByteSection) -> Result<FileType?, ByteReaderError>
        )
    }

    /// Creates a definition for a type.
    ///
    /// - Parameters:
    ///   - type: The type to define.
    ///   - ext: The usual file extension, without a dot.
    ///   - mime: The MIME type.
    ///   - check: A test for the files with the signature, or `nil` if the signature is enough.
    ///   - signature: The parts of the signature. A file must have all of them.
    init(
        _ type: FileTypeExtension,
        ext: String,
        mime: String,
        check: Check? = nil,
        @ArrayBuilder<Signature> signature: () -> [Signature]
    ) {
        self.init(FileType(type: type, ext: ext, mime: mime), check: check, signature: signature)
    }

    /// Creates a definition for an existing file type.
    ///
    /// Use this initializer if several definitions share one file type.
    ///
    /// - Parameters:
    ///   - type: The file type to define.
    ///   - check: A test for the files with the signature, or `nil` if the signature is enough.
    ///   - signature: The parts of the signature. A file must have all of them.
    init(
        _ type: FileType,
        check: Check? = nil,
        @ArrayBuilder<Signature> signature: () -> [Signature]
    ) {
        let parts = signature()
        let onlyPart = parts.count == 1 ? parts.first : nil
        self.types = [type]
        self.signature = onlyPart ?? .all(parts)
        self.decision =
            check.map { check in
                .content(reads: check.reads) { file in
                    check.matches(file).map { $0 ? type : nil }
                }
            } ?? .signature
    }

    /// Creates a definition for a format that several types share.
    ///
    /// - Parameters:
    ///   - format: The format.
    ///   - kinds: The kinds of files and their types. If a file has several kinds, the first line
    ///     decides. Each kind can occur only once.
    init<Format: FileFormat>(
        _ format: Format.Type,
        @ArrayBuilder<Kind<Format>> kinds: () -> [Kind<Format>]
    ) {
        self.init(kinds: kinds())
    }

    /// Creates a definition for a format with a fixed list of kinds.
    ///
    /// This initializer also makes sure, in a debug build, that each kind has a file type.
    ///
    /// - Parameters:
    ///   - format: The format.
    ///   - kinds: The kinds of files and their types. If a file has several kinds, the first line
    ///     decides. Each kind can occur only once.
    init<Format: FileFormat & CaseIterable>(
        _ format: Format.Type,
        @ArrayBuilder<Kind<Format>> kinds: () -> [Kind<Format>]
    ) {
        let kinds = kinds()
        assert(
            Set(kinds.flatMap(\.alternatives)).isSuperset(of: Format.allCases),
            "A kind of \(Format.self) has no file type"
        )
        self.init(kinds: kinds)
    }

    private init<Format: FileFormat>(kinds: [Kind<Format>]) {
        let positions = Dictionary(
            uniqueKeysWithValues: kinds.enumerated().flatMap { position, kind in
                kind.alternatives.map { ($0, position) }
            }
        )
        self.types = kinds.map(\.type)
        self.signature = Format.signature
        self.decision = .content(reads: Format.reads) { file in
            Format.kinds(in: file).map { found in
                found.lowestPosition { positions[$0] }.map { kinds[$0].type }
            }
        }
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
            case .content(reads: .fullFile, _): .fullFile
            case .content(reads: .prefix(let count), _): .prefix(max(count, signature.length))
            case .signature: .prefix(signature.length)
        }
    }

    /// Returns the type of a file that has the signature of the definition.
    ///
    /// A file can have the correct signature and be damaged after it. The result is then `nil`, so
    /// that a later definition can still find a more general type.
    ///
    /// - Parameter file: The file to read. Its first bytes must match the signature.
    /// - Returns: The type, or `nil` if the definition does not match the file. The result is a
    ///   failure only if the system cannot read the file.
    func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
        switch decision {
            case .signature: .success(types.first)
            case .content(_, let type): type(file).ignoringDamage()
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
