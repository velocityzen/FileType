import Bytes

/// Finds the type of a document of Apple iWork from the entries of its archive, or `nil` if the
/// archive is something else.
///
/// The apps write the same kinds of entries, so only a few names say which app made a document.
func iWorkFormat(
    _ entries: [ZipEntry],
    in archive: ByteSection
) -> Result<FileTypeExtension?, ByteReaderError> {
    guard let mainPart = entries.first(where: { $0.name == "Index/Document.iwa" }) else {
        return .success(nil)
    }
    if entries.contains(where: { isTemplateSlide($0.name) }) {
        return .success(.key)
    }
    guard entries.contains(where: { $0.name.hasPrefix("Index/Tables/") }) else {
        return .success(.pages)
    }
    // Each spreadsheet has tables, but a document of Pages can have them too
    return mainPart.start(upTo: 32, in: archive).map { start in
        start.map(isPagesDocument) ?? false ? .pages : .numbers
    }
}

/// Returns `true` for a template of the slides. Each presentation has one or more of them.
private func isTemplateSlide(_ name: String) -> Bool {
    // Older versions of Keynote use the second name
    name.hasPrefix("Index/TemplateSlide") || name.hasPrefix("Index/MasterSlide")
}

/// Returns `true` if the first object in the main part has the type of a Pages document.
///
/// The main part is a list of objects, and each has a number for its type. The first object of
/// Pages has the type 10,000, and the first object of the other apps has the type 1.
private func isPagesDocument(_ start: [UInt8]) -> Bool {
    // The number of the field, and then 10,000 in the form of Protocol Buffers
    start.contains([0x08, 0x90, 0x4E])
}
