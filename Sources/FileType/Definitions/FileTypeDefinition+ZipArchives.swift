extension FileTypeDefinition {
    /// ZIP archives, and the documents, packages and apps that are ZIP archives.
    @ArrayBuilder<FileTypeDefinition> static var zipArchives: [FileTypeDefinition] {
        // The entries of the archive show which type it is
        FileTypeDefinition(reads: .fullFile, check: zipType(of:)) {
            .zip
        } types: {
            FileType(type: .apk, ext: "apk", mime: "application/vnd.android.package-archive")
            FileType(type: .jar, ext: "jar", mime: "application/java-archive")
            FileType(type: .xpi, ext: "xpi", mime: "application/x-xpinstall")
            FileType(type: .key, ext: "key", mime: "application/vnd.apple.keynote")
            FileType(type: .numbers, ext: "numbers", mime: "application/vnd.apple.numbers")
            FileType(type: .pages, ext: "pages", mime: "application/vnd.apple.pages")
            ZipDocument.all.map(\.fileType)
        }
        FileTypeDefinition(.zip, ext: "zip", mime: "application/zip") { .zip }
    }
}

extension Signature {
    /// The start of a ZIP archive: the letters `PK` and the kind of the first record.
    fileprivate static let zip: Signature = .all([
        "PK",
        .any([3, 5, 7].map { .bytes([$0], at: 2) }),
        .any([4, 6, 8].map { .bytes([$0], at: 3) }),
    ])
}
