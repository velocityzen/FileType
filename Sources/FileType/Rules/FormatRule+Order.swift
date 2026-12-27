extension FormatRule {
    /// All rules, in the order in which they look at a file. The first rule that matches wins.
    ///
    /// The list is made only once.
    static let all: [FormatRule] = ordered

    /// The order is important where two rules match the same file:
    ///
    /// - Inside a group, a rule for a format comes before the rule for its container, and a long
    ///   signature comes before a short one. For example, JPEG-LS is before JPEG.
    /// - The rules in ``isoMedia`` are early. Such a file starts with the size of its first part,
    ///   and the bytes of a size can look like a short signature.
    /// - ``weakSignatures`` and ``mpegAudio`` come last.
    @ListBuilder<FormatRule> private static var ordered: [FormatRule] {
        images
        isoMedia
        zipArchives
        audio
        oggFiles
        video
        documents
        textFiles
        archives
        programs
        data
        fonts
        weakSignatures
        mpegAudio
    }

    /// The number of bytes at the start of a file that decide about all signatures.
    static let longestSignature = all.map(\.signature.length).max() ?? 0
}
