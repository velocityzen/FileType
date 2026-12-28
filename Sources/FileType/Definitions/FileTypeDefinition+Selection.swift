import FP

extension FileTypeDefinition {
    /// Returns the definitions that can find a type, in the order of the search.
    static func definitions(for type: FileTypeExtension) -> [FileTypeDefinition] {
        definitionsByExtension[type] ?? []
    }

    /// Returns the definitions that can find a type in one of the MIME groups, in the order of the
    /// search.
    ///
    /// Each definition finds only the types that are in the groups.
    static func definitions(for groups: [FileTypeMIMEGroup]) -> [FileTypeDefinition] {
        // Most searches are for one group, so these lists are ready to use
        if groups.count == 1, let group = groups.first {
            return definitionsByMIMEGroup[group] ?? []
        }
        return all.compactMap { definition in
            definition.limited { groups.contains($0.mimeGroup) }
        }
    }

    private static let definitionsByExtension = definitions(groupedBy: \.type)
    private static let definitionsByMIMEGroup = definitions(groupedBy: \.mimeGroup)

    /// Groups all definitions by a property of the types that they find.
    ///
    /// A definition that finds several types can be in several groups. In each group, it finds only
    /// the types of that group.
    ///
    /// - Parameter key: A closure that returns the group of a type.
    private static func definitions<Key: Hashable>(
        groupedBy key: (FileType) -> Key
    ) -> [Key: [Self]] {
        all.reduce(into: [:]) { definitions, definition in
            for value in Set(definition.types.map(key)) {
                definitions[value, default: []] += [definition.limited { key($0) == value }]
                    .compact()
            }
        }
    }
}
