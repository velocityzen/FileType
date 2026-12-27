import FP

extension FormatRule {
    /// Returns the rules that can find a type with an extension, in their order.
    static func rules(for type: FileTypeExtension) -> [FormatRule] {
        rulesByExtension[type] ?? []
    }

    /// Returns the rules that can find a type in one of the groups, in their order.
    static func rules(for groups: [FileTypeMIMEGroup]) -> [FormatRule] {
        // The search in one group is the most frequent one
        if groups.count == 1, let group = groups.first {
            return rulesByMIMEGroup[group] ?? []
        }
        return all.compactMap { rule in
            rule.limited { groups.contains($0.fileType.mimeGroup) }
        }
    }

    private static let rulesByExtension = rules(by: \.type)
    private static let rulesByMIMEGroup = rules(by: \.mimeGroup)

    /// Sorts the rules by a property of the types that they find.
    ///
    /// A rule that finds several types is in each of their lists, and there it finds only the
    /// types of that list.
    private static func rules<Key: Hashable>(by key: (FileType) -> Key) -> [Key: [FormatRule]] {
        all.reduce(into: [:]) { rules, rule in
            for value in Set(rule.formats.map { key($0.fileType) }) {
                rules[value, default: []] += [rule.limited { key($0.fileType) == value }].compact()
            }
        }
    }
}
