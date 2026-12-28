extension FileTypeDefinition {
    /// Returns the definitions that can find a type, in the order of the search.
    static func definitions(for type: FileTypeExtension) -> [FileTypeDefinition] {
        definitionsByExtension[type] ?? []
    }

    /// Returns the definitions that can find a type in one of the MIME groups, in the order of the
    /// search.
    ///
    /// A definition with several types can also find types that are not in the groups.
    static func definitions(for groups: [FileTypeMIMEGroup]) -> [FileTypeDefinition] {
        positions(for: groups).map { all[$0] }
    }

    /// Returns the positions in ``all`` of the definitions that can find a type in one of the MIME
    /// groups.
    static func positions(for groups: [FileTypeMIMEGroup]) -> [Int] {
        // Most searches are for one group, so these lists are ready to use
        if groups.count == 1, let group = groups.first {
            return positionsByMIMEGroup[group] ?? []
        }
        return all.indices.filter { all[$0].canFindType(in: groups) }
    }

    /// Returns a Boolean value that indicates whether the definition can find a type in one of the
    /// MIME groups.
    func canFindType(in groups: [FileTypeMIMEGroup]) -> Bool {
        types.contains { groups.contains($0.mimeGroup) }
    }

    private static let definitionsByExtension: [FileTypeExtension: [FileTypeDefinition]] =
        all.reduce(into: [:]) { definitions, definition in
            for type in Set(definition.types.map(\.type)) {
                definitions[type, default: []].append(definition)
            }
        }

    private static let positionsByMIMEGroup: [FileTypeMIMEGroup: [Int]] =
        Dictionary(
            uniqueKeysWithValues: FileTypeMIMEGroup.allCases.map { group in
                (group, all.indices.filter { all[$0].canFindType(in: [group]) })
            }
        )
}
