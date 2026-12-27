extension FileTypeDefinition {
    /// The definitions for ZIP archives, and for the documents, packages and apps in them.
    @ListBuilder<FileTypeDefinition> static var zipArchives: [FileTypeDefinition] {
        // The entries of the archive show what it is
        FileTypeDefinition(reads: .fullFile, check: zipFormat) {
            .zip
        } types: {
            FileType(type: .apk, ext: "apk", mime: "application/vnd.android.package-archive")
            FileType(type: .jar, ext: "jar", mime: "application/java-archive")
            FileType(type: .xpi, ext: "xpi", mime: "application/x-xpinstall")
            FileType(type: .key, ext: "key", mime: "application/vnd.apple.keynote")
            FileType(type: .numbers, ext: "numbers", mime: "application/vnd.apple.numbers")
            FileType(type: .pages, ext: "pages", mime: "application/vnd.apple.pages")
            ZipDocument.all.map(\.type)
        }
        FileTypeDefinition(.zip, ext: "zip", mime: "application/zip") { .zip }
    }
}

extension Signature {
    /// The headers that can be at the start of a ZIP archive.
    fileprivate static let zip: Signature = .all([
        "PK",
        .any([3, 5, 7].map { .bytes([$0], at: 2) }),
        .any([4, 6, 8].map { .bytes([$0], at: 3) }),
    ])
}
