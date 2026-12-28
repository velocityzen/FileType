/// A result builder that collects the values in a closure into an array.
///
/// Each expression in the closure is one value or an array of values. A `for` loop also works:
///
/// ```swift
/// @ArrayBuilder<String> var extensions: [String] {
///     "jpg"
///     ["tif", "tiff"]
///     for version in 2...3 {
///         "cr\(version)"
///     }
/// }
/// // ["jpg", "tif", "tiff", "cr2", "cr3"]
/// ```
///
/// An empty closure does not compile. This is intentional, because a signature without parts
/// matches every file.
@resultBuilder
enum ArrayBuilder<Element> {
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
