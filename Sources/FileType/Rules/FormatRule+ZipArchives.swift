extension FormatRule {
    /// The rules for ZIP archives, and for the documents, packages and apps in them.
    @ListBuilder<FormatRule> static var zipArchives: [FormatRule] {
        // The entries of the archive show what it is
        FormatRule(reads: .fullFile, check: zipFormat) {
            .zip
        } types: {
            FileType(type: .apk, ext: "apk", mime: "application/vnd.android.package-archive")
            FileType(type: .jar, ext: "jar", mime: "application/java-archive")
            FileType(type: .xpi, ext: "xpi", mime: "application/x-xpinstall")
            ZipDocument.all.map(\.type)
        }
        FormatRule(.zip, ext: "zip", mime: "application/zip") { .zip }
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
