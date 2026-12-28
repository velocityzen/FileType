import Bytes
import Foundation

/// A ZIP archive, which can be a document, a package or an app.
///
/// The names and the content of a few entries show what the archive is.
enum Zip: FileFormat {
    /// An archive with the signature of a Firefox add-on.
    case mozillaSignature
    /// A document that contains a MIME type, which is in lowercase here.
    ///
    /// EPUB books and OpenDocument files have it in the entry `mimetype`. Microsoft Office files and
    /// 3MF models list the types of their parts in the entry `[Content_Types].xml`.
    case mimeType(Substring)
    /// An archive with the code or the manifest of an Android app.
    case androidProgram
    /// An archive with the manifest of a Java archive.
    case javaManifest
    /// An archive with a 3MF model.
    case model
    /// The documents of the Apple iWork apps.
    case keynote, numbers, pages

    /// The start of a ZIP archive: the letters `PK` and the kind of the first record.
    static let signature: Signature = .all([
        "PK",
        .any([3, 5, 7].map { .bytes([$0], at: 2) }),
        .any([4, 6, 8].map { .bytes([$0], at: 3) }),
    ])
    static let reads = FileTypeDataRequirement.fullFile
    /// The MIME type of the main part of a 3MF model.
    static let modelMIMEType: Substring = "application/vnd.ms-package.3dmanufacturing-3dmodel+xml"

    /// Returns the kinds of an archive.
    ///
    /// This function looks at the names of all entries, and reads the content of at most three. If
    /// several entries have the same name, it reads only the first one. So an archive with a
    /// thousand such entries does not take more time.
    ///
    /// - Parameter archive: The archive to read.
    static func kinds(in archive: ByteSection) -> Result<Set<Zip>, ByteReaderError> {
        zipEntries(in: archive).flatMap { entries in
            entries.text(ofEntryNamed: "mimetype", in: archive).flatMap { mimeType in
                entries.text(ofEntryNamed: "[Content_Types].xml", in: archive).flatMap { types in
                    iWorkDocument(from: entries, in: archive).map { document in
                        var kinds: Set<Zip> = []
                        // A loop over the entries themselves retains and releases each one
                        for position in entries.indices {
                            if let kind = Zip(entryName: entries[position].name) {
                                kinds.insert(kind)
                            }
                        }
                        if let mimeType {
                            kinds.insert(.mimeType(mimeType.lowercased()[...]))
                        }
                        if let mimeType = types.flatMap(mainPartMIMEType(inContentTypes:)) {
                            kinds.insert(.mimeType(mimeType))
                        }
                        if let document {
                            kinds.insert(document)
                        }
                        return kinds
                    }
                }
            }
        }
    }

    /// Creates the kind that the name of an entry shows, or `nil` if it shows none.
    private init?(entryName name: String) {
        switch name {
            case "META-INF/mozilla.rsa": self = .mozillaSignature
            case "META-INF/MANIFEST.MF": self = .javaManifest
            case _ where isAndroidProgram(name): self = .androidProgram
            case _ where name.hasPrefix("3D/") && name.hasSuffix(".model"): self = .model
            default: return nil
        }
    }
}

extension Kind<Zip> {
    /// Creates a line for a document that contains its own MIME type.
    ///
    /// - Parameters:
    ///   - type: The type of the document.
    ///   - ext: The usual file extension, without a dot.
    ///   - mime: The MIME type, which the document also contains, in lowercase.
    ///   - others: Other MIME types that some programs write, in lowercase.
    init(document type: FileTypeExtension, ext: String, mime: String, also others: String...) {
        self.init(
            alternatives: ([mime] + others).map { .mimeType($0[...]) },
            type: FileType(type: type, ext: ext, mime: mime)
        )
    }
}

extension [ZipEntry] {
    /// Returns the text of the first entry with a name, or `nil` if there is no such entry.
    fileprivate func text(
        ofEntryNamed name: String,
        in archive: ByteSection
    ) -> Result<String?, ByteReaderError> {
        first { $0.name == name }?.text(in: archive) ?? .success(nil)
    }
}

/// Returns a Boolean value that indicates whether an entry is the manifest or the code of an
/// Android app.
///
/// The files with the code are `classes.dex`, `classes2.dex` and so on.
///
/// - Parameter name: The name of the entry.
private func isAndroidProgram(_ name: String) -> Bool {
    name == "AndroidManifest.xml"
        || name.hasPrefix("classes") && name.hasSuffix(".dex")
            && name.dropFirst(7).dropLast(4).allSatisfy(\.isNumber)
}

/// Returns the MIME type of the main part of a Microsoft Office file or a 3MF model.
///
/// In an Office file, the type of the main part ends with `.main+xml`. The text before this ending
/// is the MIME type of the whole file, so the function returns only that text.
///
/// XML permits single and double quotes around the type.
///
/// - Parameter xml: The content of the entry `[Content_Types].xml`.
/// - Returns: The MIME type in lowercase, or `nil` if there is no such part.
private func mainPartMIMEType(inContentTypes xml: String) -> Substring? {
    let lowercased = xml.lowercased()
    // Most files have only double quotes, and then they do not need a copy
    let xml =
        lowercased.utf8.contains(UInt8(ascii: "'"))
        ? lowercased.replacing("'", with: "\"") : lowercased
    if let end = xml.range(of: ".main+xml\"")?.lowerBound {
        let start = xml[..<end].lastIndex(of: "\"").map(xml.index(after:)) ?? xml.startIndex
        return xml[start..<end]
    }
    return xml.contains("contenttype=\"\(Zip.modelMIMEType)\"") ? Zip.modelMIMEType : nil
}
