import Bytes

/// A definition that can find a type in some MIME groups, for a search in these groups.
///
/// The result of the search is the type that a search with all definitions finds, or `nil` if that
/// type is not in the groups. For example, a HEIC image also matches the general definition of MP4,
/// but a search for videos does not find it.
///
/// The search first uses only the candidates. If one of them finds a type in the groups, the search
/// also uses the other definitions that come before this candidate. So a file that is not in the
/// groups rarely needs more than its first bytes.
struct GroupCandidate: Sendable {
    let definition: FileTypeDefinition
    /// The types that the definition can find and that are not in the groups.
    let otherTypes: [FileType]
    /// All definitions that find only types that are not in the groups. The candidates for the same
    /// groups share this array.
    let otherDefinitions: [FileTypeDefinition]
    /// The number of the ``otherDefinitions`` that come before this definition.
    let earlierDefinitionCount: Int
}

extension GroupCandidate {
    /// Returns the candidates for some MIME groups, in the order of the search.
    static func candidates(for groups: [FileTypeMIMEGroup]) -> [GroupCandidate] {
        // Most searches are for one group, so these lists are ready to use
        if groups.count == 1, let group = groups.first {
            return candidatesByGroup[group] ?? []
        }
        return makeCandidates(for: groups)
    }

    private static let candidatesByGroup: [FileTypeMIMEGroup: [GroupCandidate]] =
        Dictionary(
            uniqueKeysWithValues: FileTypeMIMEGroup.allCases.map { ($0, makeCandidates(for: [$0])) }
        )

    /// The MIME group of each type of each definition, in the order of the search.
    ///
    /// A search in several groups needs all of them, and they come from the text of the MIME types.
    private static let typeGroups = FileTypeDefinition.all.map { $0.types.map(\.mimeGroup) }

    private static func makeCandidates(for groups: [FileTypeMIMEGroup]) -> [GroupCandidate] {
        let all = FileTypeDefinition.all
        let otherTypes = zip(all, typeGroups).map { definition, typeGroups in
            zip(definition.types, typeGroups).filter { !groups.contains($1) }.map(\.0)
        }
        let isCandidate = all.indices.map { otherTypes[$0].count < all[$0].types.count }
        let otherDefinitions = all.indices.filter { !isCandidate[$0] }.map { all[$0] }
        return all.indices.filter { isCandidate[$0] }.enumerated().map { index, position in
            GroupCandidate(
                definition: all[position],
                otherTypes: otherTypes[position],
                otherDefinitions: otherDefinitions,
                // The definitions before this one, without the earlier candidates
                earlierDefinitionCount: position - index
            )
        }
    }
}

extension [GroupCandidate] {
    /// Returns the type of a file if it is in the groups of the candidates.
    ///
    /// - Parameter file: The file to read.
    /// - Returns: The type, or `nil` if the type is not known or not in the groups. The result is a
    ///   failure only if the system cannot read the file.
    func type(of file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.contentAfterID3Headers()
            .flatMap { content in content.map(firstMatch) ?? firstMatch(in: file) }
    }

    /// Returns the type from the first candidate that matches the start of a file, if it is in the
    /// groups.
    private func firstMatch(in file: ByteSection) -> Result<FileType?, ByteReaderError> {
        file.decode(at: 0, upTo: FileTypeDefinition.longestSignatureLength) { start in
            // This is a loop because a closure cannot capture the span
            for candidate in self where candidate.definition.signature.matches(start) {
                switch candidate.definition.type(of: file) {
                    case .success(nil): continue
                    case .success(let type?) where candidate.otherTypes.contains(type):
                        return .success(nil)
                    case .success(let type):
                        return candidate.otherDefinitions
                            .firstMatch(
                                in: file,
                                start: start,
                                before: candidate.earlierDefinitionCount
                            )
                            .map { $0 == nil ? type : nil }
                    case .failure(let error): return .failure(error)
                }
            }
            return .success(nil)
        }
        .flatMap(\.self)
    }
}
