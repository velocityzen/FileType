/// Makes a list from the values in a block, one on each line. A line can also be a list.
///
/// An empty block does not compile. A signature without parts matches every file.
@resultBuilder
enum ListBuilder<Element> {
    static func buildExpression(_ element: Element) -> [Element] {
        [element]
    }

    static func buildExpression(_ elements: [Element]) -> [Element] {
        elements
    }

    static func buildBlock(_ first: [Element], _ others: [Element]...) -> [Element] {
        first + others.flatMap(\.self)
    }

    static func buildArray(_ parts: [[Element]]) -> [Element] {
        parts.flatMap(\.self)
    }
}
