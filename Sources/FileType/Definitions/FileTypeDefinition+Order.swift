extension FileTypeDefinition {
    /// All definitions, in the order in which they look at a file. The first one that matches wins.
    ///
    /// The list is made only once.
    static let all: [FileTypeDefinition] = ordered

    /// The order is important where two definitions match the same file:
    ///
    /// - Inside a group, a definition for a format comes before the one for its container, and a
    ///   long signature comes before a short one. For example, JPEG-LS is before JPEG.
    /// - The definitions in ``isoMedia`` are early. Such a file starts with the size of its first
    ///   part, and the bytes of a size can look like a short signature.
    /// - ``weakSignatures`` and ``mpegAudio`` come late, because other files can also match them.
    /// - ``discImages`` comes last. It reads another part of the file, so only a file that nothing
    ///   else matches has this cost.
    @ListBuilder<FileTypeDefinition> private static var ordered: [FileTypeDefinition] {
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
        discImages
    }

    /// The number of bytes at the start of a file that decide about all signatures.
    static let longestSignature = all.map(\.signature.length).max() ?? 0
}
