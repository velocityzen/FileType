import Bytes

/// The complete definition of one type, or of a few types with the same start: their extensions,
/// their MIME types, and the way to recognize them.
///
/// To add a type, add a case to ``FileTypeExtension`` and a definition to one of the groups in
/// ``FileTypeDefinition/all``.
struct FileTypeDefinition: Sendable {
    /// The types that the definition can find.
    let types: [FileType]
    /// The condition on the start of the file. If the file does not meet it, the definition does
    /// not match.
    let signature: Signature
    private let decision: Decision

    /// The way in which a definition finds the type of a file that has the signature.
    private enum Decision {
        /// The signature is enough.
        case signature
        /// A look at more of the file decides.
        case check(reads: FileTypeDataRequirement, Check)
    }

    /// Finds the type in the contents of a file, or `nil` if it is none that the check knows.
    ///
    /// A check does not look at its offsets before it uses them. A read outside the file fails
    /// with ``ByteReaderError/damaged``, and then the definition does not match.
    typealias Check = @Sendable (ByteSection) -> Result<FileTypeExtension?, ByteReaderError>

    /// Defines a type that its signature alone identifies.
    init(
        _ type: FileTypeExtension,
        ext: String,
        mime: String,
        @ListBuilder<Signature> signature: () -> [Signature]
    ) {
        self.init(FileType(type: type, ext: ext, mime: mime), signature: signature)
    }

    /// Makes a definition for a type that has more than one definition.
    init(_ type: FileType, @ListBuilder<Signature> signature: () -> [Signature]) {
        self.init(types: [type], parts: signature(), decision: .signature)
    }

    /// Defines types that need a look at more of the file.
    ///
    /// - Parameters:
    ///   - requirement: The part of the file that the check reads.
    ///   - check: Finds the type in the contents of the file.
    ///   - signature: The condition on the start of the file.
    ///   - types: The types that the check can find. Each has another extension.
    init(
        reads requirement: FileTypeDataRequirement,
        check: @escaping Check,
        @ListBuilder<Signature> signature: () -> [Signature],
        @ListBuilder<FileType> types: () -> [FileType]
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
    /// The number of bytes at the start of a file that can show that the definition does not match.
    var minimumPrefix: Int {
        switch requirement {
            case .prefix(let count): count
            case .fullFile: signature.length
        }
    }

    /// The part of a file that the definition needs.
    var requirement: FileTypeDataRequirement {
        switch decision {
            case .check(reads: .fullFile, _): .fullFile
            case .check(reads: .prefix(let count), _): .prefix(max(count, signature.length))
            case .signature: .prefix(signature.length)
        }
    }

    /// Returns the definition without the other types, or `nil` if it can find none of these.
    func limited(to isAllowed: (FileType) -> Bool) -> FileTypeDefinition? {
        let types = types.filter(isAllowed)
        return types.isEmpty
            ? nil : FileTypeDefinition(types: types, signature: signature, decision: decision)
    }

    /// Finds the type of a file that has the signature of the definition.
    ///
    /// A file can have the signature of a type and be damaged after it. Then this definition does
    /// not match, and a later one can still find a more general type. The result is a failure only
    /// if the file cannot be read.
    fileprivate func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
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
    /// Finds the type of a file with the first definition that matches.
    ///
    /// An ID3 header can be before any audio format. If there is one, only the contents after it
    /// count, because the text or the image in the header can have the signature of another type.
    ///
    /// - Returns: The type, or `nil` if no definition matches. The result is a failure if the file
    ///   cannot be read.
    func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.contentAfterID3Header()
            .flatMap { content in content.map(firstMatch) ?? firstMatch(in: file) }
    }

    private func firstMatch(in file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.decode(at: 0, upTo: FileTypeDefinition.longestSignature) { start in
            // A loop, because a closure cannot use the span
            for definition in self where definition.signature.matches(start) {
                switch definition.type(of: file) {
                    case .success(nil): continue
                    case let result: return result
                }
            }
            return .success(nil)
        }
        .flatMap(\.self)
    }
}
