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
    /// Returns the type of a file, from the first definition that matches.
    ///
    /// Any audio file can start with an ID3 header. The text or the image in this header can look
    /// like the signature of another type, so this function skips the header.
    ///
    /// - Parameter file: The file to read.
    /// - Returns: The type, or `nil` if no definition matches. The result is a failure only if the
    ///   system cannot read the file.
    func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.contentAfterID3Header()
            .flatMap { content in content.map(firstMatch) ?? firstMatch(in: file) }
    }

    /// Returns the type from the first definition that matches the start of a file.
    private func firstMatch(in file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.decode(at: 0, upTo: FileTypeDefinition.longestSignatureLength) { start in
            // This is a loop because a closure cannot capture the span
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

extension FileTypeDefinition {
    /// Returns the type of a file if it is in one of the MIME groups.
    ///
    /// The result is the type that a search with all definitions finds, or `nil` if that type is
    /// not in the groups. For example, a HEIC image also matches the general definition of MP4, but
    /// a search for videos does not find it.
    ///
    /// This function first uses only the definitions that can find a type in the groups. If one of
    /// them finds such a type, the function also uses the other definitions that come before it. So
    /// a file that is not in the groups rarely needs more than its first bytes.
    ///
    /// - Parameters:
    ///   - file: The file to read.
    ///   - groups: The MIME groups to look for.
    /// - Returns: The type, or `nil` if the type is not known or not in the groups. The result is a
    ///   failure only if the system cannot read the file.
    static func type(
        of file: ByteSection,
        in groups: [FileTypeMIMEGroup]
    ) -> Result<FileType?, ByteReaderError> {
        file.contentAfterID3Header()
            .flatMap { content in firstMatch(in: content ?? file, groups: groups) }
    }

    /// Returns the type from the first definition that matches the start of a file, if it is in one
    /// of the MIME groups.
    private static func firstMatch(
        in file: ByteSection,
        groups: [FileTypeMIMEGroup]
    ) -> Result<FileType?, ByteReaderError> {
        file.decode(at: 0, upTo: longestSignatureLength) { start in
            // These are loops because a closure cannot capture the span
            for position in positions(for: groups) where all[position].signature.matches(start) {
                switch all[position].type(of: file) {
                    case .success(nil): continue
                    case .success(let type?) where groups.contains(type.mimeGroup):
                        return hasOtherType(file, start: start, before: position, groups: groups)
                            .map { $0 ? nil : type }
                    // The file has a type in another group
                    case .success: return .success(nil)
                    case .failure(let error): return .failure(error)
                }
            }
            return .success(nil)
        }
        .flatMap(\.self)
    }

    /// Returns a Boolean value that indicates whether an earlier definition finds a type that is
    /// not in the MIME groups.
    ///
    /// - Parameters:
    ///   - file: The file to read.
    ///   - start: The first bytes of the file.
    ///   - position: The position in ``all`` of the definition that found a type in the groups. The
    ///     earlier definitions for types in the groups did not match the file.
    ///   - groups: The MIME groups to look for.
    private static func hasOtherType(
        _ file: ByteSection,
        start: RawSpan,
        before position: Int,
        groups: [FileTypeMIMEGroup]
    ) -> Result<Bool, ByteReaderError> {
        for definition in all[..<position]
        where definition.signature.matches(start) && !definition.canFindType(in: groups) {
            switch definition.type(of: file) {
                case .success(nil): continue
                case .success: return .success(true)
                case .failure(let error): return .failure(error)
            }
        }
        return .success(false)
    }
}
