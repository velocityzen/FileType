import Bytes

/// A way to recognize one format, or to tell a few formats with the same start apart.
struct FormatRule: Sendable {
    /// The formats that the rule can find.
    let formats: [Format]
    /// The condition on the start of the file. If the file does not meet it, the rule ends here.
    let signature: Signature
    private let decision: Decision

    /// The way in which a rule finds the format of a file that has the signature.
    private enum Decision {
        /// The signature is enough.
        case signature(Format)
        /// A look at more of the file decides.
        case check(reads: FileTypeDataRequirement, Check)
    }

    /// Finds the format in the contents of a file, or `nil` if it is none that the check knows.
    ///
    /// A check does not look at its offsets before it uses them. A read outside the file fails
    /// with ``ByteReaderError/damaged``, and then the rule does not match.
    typealias Check = @Sendable (ByteSection) -> Result<Format?, ByteReaderError>

    /// Makes a rule for a format that its signature alone identifies.
    init(_ format: Format, _ signature: Signature) {
        self.formats = [format]
        self.signature = signature
        self.decision = .signature(format)
    }

    /// Makes a rule for formats that need a look at more of the file.
    ///
    /// - Parameters:
    ///   - formats: The formats that the check can find.
    ///   - signature: The condition on the start of the file.
    ///   - requirement: The part of the file that the check reads.
    ///   - check: Finds the format in the contents of the file.
    init(
        _ formats: [Format], _ signature: Signature, reads requirement: FileTypeDataRequirement,
        check: @escaping Check
    ) {
        self.formats = formats
        self.signature = signature
        self.decision = .check(reads: requirement, check)
    }

    private init(_ rule: FormatRule, formats: [Format]) {
        self.formats = formats
        self.signature = rule.signature
        self.decision = rule.decision
    }
}

extension FormatRule {
    /// The number of bytes at the start of a file that can show that the rule does not match.
    var minimumPrefix: Int {
        switch requirement {
            case .prefix(let count): count
            case .fullFile: signature.length
        }
    }

    /// The part of a file that the rule needs.
    var requirement: FileTypeDataRequirement {
        switch decision {
            case .check(reads: .fullFile, _): .fullFile
            case .check(reads: .prefix(let count), _): .prefix(max(count, signature.length))
            case .signature: .prefix(signature.length)
        }
    }

    /// Returns the rule without the other formats, or `nil` if it can find none of these.
    func limited(to isAllowed: (Format) -> Bool) -> FormatRule? {
        let formats = formats.filter(isAllowed)
        return formats.isEmpty ? nil : FormatRule(self, formats: formats)
    }

    /// Finds the format of a file that has the signature of the rule.
    ///
    /// A file can have the signature of a format and be damaged after it. Then this rule does not
    /// match, and a later rule can still find a more general format. The result is a failure only
    /// if the file cannot be read.
    fileprivate func format(of file: ByteSection) -> Result<Format?, ByteReaderError> {
        switch decision {
            case .signature(let format): .success(format)
            case .check(_, let check):
                check(file)
                    .map { format in format.flatMap { formats.contains($0) ? $0 : nil } }
                    .ignoringDamage()
        }
    }
}

extension [FormatRule] {
    /// Finds the format of a file with the first rule that matches.
    ///
    /// An ID3 header can be before any audio format. If there is one, only the contents after it
    /// count, because the text or the image in the header can have the signature of another format.
    ///
    /// - Returns: The format, or `nil` if no rule matches. The result is a failure if the file
    ///   cannot be read.
    func format(of file: ByteSection) -> Result<Format?, ByteReaderError> {
        file.contentAfterID3Header()
            .flatMap { content in content.map(firstMatch) ?? firstMatch(in: file) }
    }

    private func firstMatch(in file: ByteSection) -> Result<Format?, ByteReaderError> {
        file.decode(at: 0, upTo: FormatRule.longestSignature) { start in
            // A loop, because a closure cannot use the span
            for rule in self where rule.signature.matches(start) {
                switch rule.format(of: file) {
                    case .success(nil): continue
                    case let result: return result
                }
            }
            return .success(nil)
        }
        .flatMap(\.self)
    }
}
