import Bytes

/// A search for the types in some MIME groups.
///
/// The result of the search is the type that a search with all definitions finds, or `nil` if that
/// type is not in the groups. For example, a HEIC image also matches the general definition of MP4,
/// but a search for videos does not find it.
///
/// The search first uses only the definitions that can find a type in the groups. If one of them
/// finds such a type, the search also uses the other definitions that come before it. So a file that
/// is not in the groups rarely needs more than its first bytes.
struct GroupSearch: Sendable {
    let groups: MIMEGroupSet
}

extension GroupSearch {
    /// The definitions that can find a type in the groups, in the order of the search.
    var definitions: [FileTypeDefinition] {
        zip(FileTypeDefinition.all, Self.definitionGroups)
            .filter { _, definitionGroups in !groups.isDisjoint(with: definitionGroups) }
            .map(\.0)
    }

    /// For each definition in ``FileTypeDefinition/all``, the groups of the types that it can find.
    ///
    /// The groups come from the text of the MIME types, so a search does not compute them again.
    private static let definitionGroups = FileTypeDefinition.all.map { definition in
        MIMEGroupSet(definition.types.map(\.mimeGroup))
    }

    /// Returns the type of a file if it is in the groups.
    ///
    /// - Parameters:
    ///   - file: The file to read.
    ///   - isComplete: A Boolean value that indicates whether these are all bytes of the file.
    /// - Returns: The type, or `nil` if the type is not known or not in the groups. The result is a
    ///   failure only if the system cannot read the file.
    func type(of file: ByteSection, isComplete: Bool) -> Result<FileType?, ByteReaderError> {
        file.searchAfterID3Headers(
            length: FileTypeDefinition.longestSignatureLength,
            isComplete: isComplete
        ) { content, start, place in
            let match: Result<FileType?, ByteReaderError> =
                place == .insideHeader ? .success(nil) : firstMatch(in: content, start: start)
            guard place != .start, groups.contains(.audio), case .success(nil) = match else {
                return match
            }
            // The file can have a type in another group, or it can be a damaged MP3 file. Only a
            // search with all definitions shows which one it is.
            return FileTypeDefinition.all
                .type(ofContent: content, start: start, place: place)
                .map { type in
                    type.flatMap { groups.contains(MIMEGroupSet([$0.mimeGroup])) ? $0 : nil }
                }
        }
    }

    /// Returns the type from the first definition that matches the start of a file, if it is in the
    /// groups.
    private func firstMatch(
        in file: ByteSection,
        start: RawSpan
    ) -> Result<FileType?, ByteReaderError> {
        let (all, definitionGroups) = (FileTypeDefinition.all, Self.definitionGroups)
        // This is a loop because a closure cannot capture the span
        for position in all.indices
        where !groups.isDisjoint(with: definitionGroups[position])
            && all[position].signature.matches(start)
        {
            switch all[position].type(of: file) {
                case .success(nil): continue
                // Most definitions find types of only one group, so the type itself does not matter
                case .success(let type?)
                where !groups.isSuperset(of: definitionGroups[position])
                    && !groups.contains(MIMEGroupSet([type.mimeGroup])):
                    return .success(nil)
                case .success(let type):
                    return hasOtherMatch(in: file, start: start, before: position)
                        .map { $0 ? nil : type }
                case .failure(let error): return .failure(error)
            }
        }
        return .success(nil)
    }

    /// Returns a Boolean value that indicates whether a definition without types in the groups
    /// finds the type of a file.
    ///
    /// - Parameters:
    ///   - file: The file to read.
    ///   - start: The first bytes of the file.
    ///   - end: The position of the first definition that this function does not use.
    private func hasOtherMatch(
        in file: ByteSection,
        start: RawSpan,
        before end: Int
    ) -> Result<Bool, ByteReaderError> {
        let (all, definitionGroups) = (FileTypeDefinition.all, Self.definitionGroups)
        // This is a loop because a closure cannot capture the span
        for position in 0..<end
        where groups.isDisjoint(with: definitionGroups[position])
            && all[position].signature.matches(start)
        {
            switch all[position].type(of: file) {
                case .success(nil): continue
                case .success: return .success(true)
                case .failure(let error): return .failure(error)
            }
        }
        return .success(false)
    }
}
