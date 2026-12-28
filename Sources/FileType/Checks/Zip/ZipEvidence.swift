import Bytes
import Foundation

/// Returns the type of a ZIP archive that can be a document, a package or an app.
///
/// The entries of the archive show what it is. The result is `nil` if they show nothing special.
func zipType(of archive: ByteSection) -> Result<FileTypeExtension?, ByteReaderError> {
    zipEntries(in: archive)
        .flatMap { entries in ZipEvidence.collect(from: entries, in: archive) }
        .map(\.type)
}

/// The facts about a ZIP archive that decide its type.
struct ZipEvidence: Equatable {
    /// The content of the entry `mimetype`, which EPUB books and OpenDocument files have.
    var mimeType: String?
    /// The MIME type of the main part, which Microsoft Office files and 3MF models have.
    var mainPartMIMEType: String?
    /// A Boolean value that indicates whether the archive has the signature of a Firefox add-on.
    var hasMozillaSignature = false
    /// A Boolean value that indicates whether the archive has the code or the manifest of an
    /// Android app.
    var hasAndroidProgram = false
    /// A Boolean value that indicates whether the archive has the manifest of a Java archive.
    var hasJavaManifest = false
    /// A Boolean value that indicates whether the archive has a 3MF model.
    var hasModel = false
    /// The type of the Apple iWork document in the archive.
    var iWorkType: FileTypeExtension?
}

extension ZipEvidence {
    /// Returns the evidence in the entries of an archive.
    ///
    /// This function looks at the names of all entries, and reads the content of at most three. If
    /// several entries have the same name, it reads only the first one. So an archive with a
    /// thousand such entries does not take more time.
    ///
    /// - Parameters:
    ///   - entries: The entries of the archive.
    ///   - archive: The archive.
    /// - Returns: The evidence. The result is a failure only if the system cannot read the file.
    static func collect(
        from entries: [ZipEntry],
        in archive: ByteSection
    ) -> Result<ZipEvidence, ByteReaderError> {
        entries.text(ofEntryNamed: "mimetype", in: archive).flatMap { mimeType in
            entries.text(ofEntryNamed: "[Content_Types].xml", in: archive).flatMap { contentTypes in
                iWorkDocumentType(from: entries, in: archive).map { iWorkType in
                    ZipEvidence(
                        mimeType: mimeType,
                        mainPartMIMEType: contentTypes.flatMap(mainPartMIMEType(inContentTypes:)),
                        hasMozillaSignature: entries.contains { $0.name == "META-INF/mozilla.rsa" },
                        hasAndroidProgram: entries.contains { isAndroidProgram($0.name) },
                        hasJavaManifest: entries.contains { $0.name == "META-INF/MANIFEST.MF" },
                        hasModel: entries.contains {
                            $0.name.hasPrefix("3D/") && $0.name.hasSuffix(".model")
                        },
                        iWorkType: iWorkType
                    )
                }
            }
        }
    }

    /// The type of the archive, or `nil` if the evidence shows nothing special.
    var type: FileTypeExtension? {
        if hasMozillaSignature {
            return .xpi
        }
        return mimeType.flatMap(ZipDocument.type(withMIMEType:))
            ?? mainPartMIMEType.flatMap(ZipDocument.type(withMIMEType:))
            // An Android app also has the manifest of a Java archive, so it comes first
            ?? (hasAndroidProgram ? .apk : hasJavaManifest ? .jar : hasModel ? .threemf : iWorkType)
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
/// - Parameter xml: The content of the entry `[Content_Types].xml`.
/// - Returns: The MIME type in lowercase, or `nil` if there is no such part.
private func mainPartMIMEType(inContentTypes xml: String) -> String? {
    let xml = xml.lowercased()
    if let end = xml.range(of: ".main+xml\"")?.lowerBound {
        let start = xml[..<end].lastIndex(of: "\"").map(xml.index(after:)) ?? xml.startIndex
        return String(xml[start..<end])
    }
    let modelMIMEType = ZipDocument.modelMIMEType
    return xml.contains("contenttype=\"\(modelMIMEType)\"") ? modelMIMEType : nil
}
