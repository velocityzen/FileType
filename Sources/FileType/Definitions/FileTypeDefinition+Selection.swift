import FP

extension FileTypeDefinition {
    /// Returns the definitions that can find a type with an extension, in their order.
    static func definitions(for type: FileTypeExtension) -> [FileTypeDefinition] {
        definitionsByExtension[type] ?? []
    }

    /// Returns the definitions that can find a type in one of the groups, in their order.
    static func definitions(for groups: [FileTypeMIMEGroup]) -> [FileTypeDefinition] {
        // The search in one group is the most frequent one
        if groups.count == 1, let group = groups.first {
            return definitionsByMIMEGroup[group] ?? []
        }
        return all.compactMap { definition in
            definition.limited { groups.contains($0.mimeGroup) }
        }
    }

    private static let definitionsByExtension = definitions(by: \.type)
    private static let definitionsByMIMEGroup = definitions(by: \.mimeGroup)

    /// Sorts the definitions by a property of the types that they find.
    ///
    /// A definition that finds several types is in each of their lists, and there it finds only the
    /// types of that list.
    private static func definitions<Key: Hashable>(by key: (FileType) -> Key) -> [Key: [Self]] {
        all.reduce(into: [:]) { definitions, definition in
            for value in Set(definition.types.map(key)) {
                definitions[value, default: []] += [definition.limited { key($0) == value }]
                    .compact()
            }
        }
    }
}
