extension FileTypeDefinition {
    /// All definitions, in the order of the search. The first one that matches a file decides.
    static let all: [FileTypeDefinition] = ordered

    /// The lists of definitions, in the order of the search.
    ///
    /// The order is important if two definitions match the same file:
    ///
    /// - In each list, an exact definition comes before a more general one. For example, JPEG-LS
    ///   comes before JPEG, and a Word document comes before a ZIP archive.
    /// - ``tarArchives`` comes first, because such an archive can start with any text.
    /// - ``isoMedia`` comes early. These files start with the size of their first part, and the
    ///   bytes of a size can look like a short signature.
    /// - ``weakSignatures`` and ``mpegAudio`` come late, because files of other types can match
    ///   them by accident.
    /// - ``imagesWithAnyStart`` comes last. Each of its definitions needs one more read far from the
    ///   start of the file, so only files that nothing else matches have this cost.
    @ArrayBuilder<FileTypeDefinition> private static var ordered: [FileTypeDefinition] {
        tarArchives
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
        imagesWithAnyStart
    }

    /// The number of bytes at the start of a file that are enough for every signature.
    static let longestSignatureLength = all.map(\.signature.length).max() ?? 0
}
