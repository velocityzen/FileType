import Bytes

/// Returns the app that made an Apple iWork document: Keynote, Numbers or Pages.
///
/// The three apps use almost the same entries in their archives. Only a few entries show which app
/// made a document.
///
/// - Parameters:
///   - entries: The entries of the archive.
///   - archive: The archive.
/// - Returns: The kind of the document, or `nil` if the archive is not an iWork document.
func iWorkDocument(
    from entries: [ZipEntry],
    in archive: ByteSection
) -> Result<Zip?, ByteReaderError> {
    guard let mainPart = entries.first(where: { $0.name == "Index/Document.iwa" }) else {
        return .success(nil)
    }
    if entries.contains(where: { isTemplateSlide($0.name) }) {
        return .success(.keynote)
    }
    guard entries.contains(where: { $0.name.hasPrefix("Index/Tables/") }) else {
        return .success(.pages)
    }
    // Every Numbers spreadsheet has tables, but a Pages document can have tables too
    return mainPart.prefix(32, in: archive).map { start in
        start.map(isPagesDocument) ?? false ? .pages : .numbers
    }
}

/// Returns a Boolean value that indicates whether an entry is a slide template.
///
/// Every Keynote presentation has one or more slide templates.
///
/// - Parameter name: The name of the entry.
private func isTemplateSlide(_ name: String) -> Bool {
    // Older versions of Keynote use the name MasterSlide
    name.hasPrefix("Index/TemplateSlide") || name.hasPrefix("Index/MasterSlide")
}

/// Returns a Boolean value that indicates whether the main part belongs to a Pages document.
///
/// The main part is a list of objects, and each object has a number for its type. In a Pages
/// document, the first object has the type 10,000. In the documents of the other apps, it has the
/// type 1.
///
/// - Parameter start: The first bytes of the main part.
private func isPagesDocument(_ start: [UInt8]) -> Bool {
    // The field for the type, and then the number 10,000 in the encoding of Protocol Buffers
    start.contains([0x08, 0x90, 0x4E])
}
