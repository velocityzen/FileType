extension FileTypeDefinition {
    /// Returns the definitions that can find a type, in the order of the search.
    static func definitions(for type: FileTypeExtension) -> [FileTypeDefinition] {
        definitionsByExtension[type] ?? []
    }

    private static let definitionsByExtension: [FileTypeExtension: [FileTypeDefinition]] =
        all.reduce(into: [:]) { definitions, definition in
            for type in Set(definition.types.map(\.type)) {
                definitions[type, default: []].append(definition)
            }
        }

    /// Returns the part of a file that is enough to be sure about the types of some definitions.
    ///
    /// An earlier definition can find a more exact type in a file with the same start. For example,
    /// the first 8 bytes of a HEIC image look like MP4, and the next 4 bytes show that it is HEIC.
    /// So the result includes what the earlier definitions with a related signature need.
    ///
    /// MP3 audio can start late after an ID3 header, so MP3 needs more than its definition.
    ///
    /// - Parameter isIncluded: A closure that returns `true` for each type to look for.
    static func requirement(where isIncluded: (FileType) -> Bool) -> FileTypeDataRequirement {
        zip(all, completeRequirements)
            .filter { definition, _ in definition.types.contains(where: isIncluded) }
            .map(\.1)
            .union
            .union(.prefix(isIncluded(mp3) ? lateMP3SearchSize : 0))
    }

    /// For each definition in ``all``, its requirement and those of the earlier definitions with a
    /// related signature.
    private static let completeRequirements: [FileTypeDataRequirement] = {
        let alternatives = all.map(\.signature.alternatives)
        return all.indices.map { position in
            (0...position)
                .filter { $0 == position || alternatives[$0].isRelated(to: alternatives[position]) }
                .map { all[$0].requirement }
                .union
        }
    }()
}
