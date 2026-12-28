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
}
