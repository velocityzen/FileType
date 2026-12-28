extension Signature {
    /// The parts of one alternative of a signature. A file must have all of them.
    typealias Parts = [Signature]

    /// The alternatives of the signature, without the sizes. A file must match one of them.
    ///
    /// For example, `AnyOf` with two texts has two alternatives. The list has no alternative for a
    /// signature that is only a size, because such a signature says nothing about the content.
    var alternatives: [Parts] {
        combinations.filter { !$0.isEmpty }
    }

    private var combinations: [Parts] {
        switch self {
            case .bytes, .byte, .bits: [[self]]
            case .size: [[]]
            case .any(let parts): parts.flatMap(\.combinations)
            case .all(let parts):
                parts.reduce([[]]) { combinations, part in
                    combinations.flatMap { first in part.combinations.map { first + $0 } }
                }
        }
    }

    /// Returns a Boolean value that indicates whether every file with this part also has the other
    /// part.
    ///
    /// The signature must be one part of an alternative. The result is `false` if the bytes of this
    /// part do not decide it.
    fileprivate func includes(_ other: Signature) -> Bool {
        switch (self, other) {
            case (.bytes(let bytes, let offset), .bytes(let otherBytes, let otherOffset)):
                otherOffset >= offset
                    && bytes.dropFirst(otherOffset - offset).starts(with: otherBytes)
            case (.bytes(let bytes, let offset), .byte(let range, let otherOffset)):
                bytes.indices.contains(otherOffset - offset)
                    && range.contains(bytes[otherOffset - offset])
            case (.byte(let range, let offset), .byte(let otherRange, let otherOffset)):
                offset == otherOffset && otherRange.contains(range)
            default: false
        }
    }
}

extension [Signature.Parts] {
    /// Returns a Boolean value that indicates whether one of two signatures is a more exact form of
    /// the other.
    ///
    /// For example, each HEIC image also has the signature of MP4. If the signatures have several
    /// alternatives, one of them is enough.
    func isRelated(to other: [Signature.Parts]) -> Bool {
        contains { parts in
            other.contains { parts.includesAll(of: $0) || $0.includesAll(of: parts) }
        }
    }
}

extension Signature.Parts {
    fileprivate func includesAll(of other: Signature.Parts) -> Bool {
        other.allSatisfy { part in contains { $0.includes(part) } }
    }
}
